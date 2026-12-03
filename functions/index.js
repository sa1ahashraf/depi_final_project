const crypto = require("node:crypto");
const {initializeApp} = require("firebase-admin/app");
const {FieldValue, getFirestore} = require("firebase-admin/firestore");
const {defineSecret, defineString} = require("firebase-functions/params");
const {HttpsError, onCall, onRequest} = require("firebase-functions/v2/https");

initializeApp();

const db = getFirestore();
const paymobSecretKey = defineSecret("PAYMOB_SECRET_KEY");
const paymobHmacSecret = defineSecret("PAYMOB_HMAC_SECRET");
const paymobPublicKey = defineString("PAYMOB_PUBLIC_KEY");
const cardIntegrationId = 6086649;
const walletIntegrationId = 6090063;
const deliveryFeeCents = 1500;
const maxCartLines = 50;
const medicineDatabaseUrl =
  "https://raw.githubusercontent.com/karem505/egyptian-drug-database/" +
  "82809ebb972adf976d5301689cdab68b00346f71/data/egyptian-drugs.json";
const ignoredMedicineNameTokens = new Set([
  "MG", "MCG", "G", "GM", "ML", "L", "IU",
  "TAB", "TABS", "TABLET", "TABLETS",
  "CAP", "CAPS", "CAPSULE", "CAPSULES",
  "FCT", "FCTABS", "FC", "COATED", "ORAL", "DIS", "DISPERSIBLE",
]);
let medicineCatalog;
let medicineCatalogRequest;

const hmacFields = [
  "amount_cents",
  "created_at",
  "currency",
  "error_occured",
  "has_parent_transaction",
  "id",
  "integration_id",
  "is_3d_secure",
  "is_auth",
  "is_capture",
  "is_refunded",
  "is_standalone_payment",
  "is_voided",
  "order.id",
  "owner",
  "pending",
  "source_data.pan",
  "source_data.sub_type",
  "source_data.type",
  "success",
];

function getNestedValue(object, path) {
  return path.split(".").reduce((value, key) => value?.[key], object);
}

function isValidPaymobHmac(object, providedHmac, secret) {
  if (typeof providedHmac !== "string" ||
      !/^[0-9a-f]{128}$/i.test(providedHmac)) {
    return false;
  }
  const message = hmacFields
      .map((field) => String(getNestedValue(object, field) ?? ""))
      .join("");
  const expected = crypto
      .createHmac("sha512", secret)
      .update(message)
      .digest("hex");
  return crypto.timingSafeEqual(
      Buffer.from(expected, "hex"),
      Buffer.from(providedHmac, "hex"),
  );
}

function isExpectedPaymobPayment(object, session) {
  const expectedIntegrationId = session.paymentMethod === "paymob_card" ?
    cardIntegrationId : walletIntegrationId;
  return Number(object.integration_id) === expectedIntegrationId &&
    Number(object.order?.id) === session.paymobOrderId;
}

function requireAuthenticatedUid(request) {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "تسجيل الدخول مطلوب لإتمام الدفع.");
  }
  return request.auth.uid;
}

async function getMedicineCatalog() {
  if (medicineCatalog) return medicineCatalog;
  if (!medicineCatalogRequest) {
    medicineCatalogRequest = (async () => {
      const response = await fetch(medicineDatabaseUrl, {
        signal: AbortSignal.timeout(15000),
      });
      if (!response.ok) {
        throw new Error(`Medicine database returned ${response.status}.`);
      }
      const result = await response.json();
      if (!Array.isArray(result)) {
        throw new Error("Medicine database response is not a JSON array.");
      }
      return result;
    })();
  }
  try {
    medicineCatalog = await medicineCatalogRequest;
    return medicineCatalog;
  } catch (error) {
    medicineCatalogRequest = undefined;
    console.error("Medicine price database request failed", error.message);
    throw new HttpsError(
        "unavailable",
        "تعذر تحديث أسعار الأدوية. حاول مرة أخرى.",
    );
  }
}

function medicineNameTokens(value) {
  return String(value || "")
      .toUpperCase()
      .replace(/[^A-Z0-9\u0600-\u06FF]+/g, " ")
      .split(/\s+/)
      .filter((token) =>
        token && !ignoredMedicineNameTokens.has(token) &&
        !/^\d+(?:\.\d+)?$/.test(token));
}

function medicineNumberTokens(value) {
  return [...String(value || "").matchAll(/\d+(?:\.\d+)?/g)]
      .map((match) => match[0]);
}

function findOfficialMedicinePrice(inventory, catalog) {
  const itemNameTokens = medicineNameTokens(inventory.name);
  const itemNumbers = medicineNumberTokens(
      `${inventory.name || ""} ${inventory.unitDescription || ""}`,
  );
  if (itemNameTokens.length === 0 && itemNumbers.length === 0) return null;

  const candidates = [];
  for (const entry of catalog) {
    const price = Number(entry.price_egp);
    if (!Number.isFinite(price) || price <= 0) continue;
    const names = [entry.commercial_name_en, entry.commercial_name_ar]
        .filter((name) => typeof name === "string" && name.trim());
    const matchingLengths = [];
    for (const name of names) {
      const tokens = medicineNameTokens(name);
      const numbers = medicineNumberTokens(name);
      if (itemNameTokens.every((token) => tokens.includes(token)) &&
          itemNumbers.every((number) => numbers.includes(number))) {
        matchingLengths.push(tokens.length);
      }
    }
    if (matchingLengths.length) {
      candidates.push({
        price,
        nameLength: Math.min(...matchingLengths),
      });
    }
  }
  if (!candidates.length) return null;

  const shortestName = Math.min(...candidates.map((candidate) =>
    candidate.nameLength));
  const prices = new Set(candidates
      .filter((candidate) => candidate.nameLength === shortestName)
      .map((candidate) => candidate.price));
  return prices.size === 1 ? [...prices][0] : null;
}

async function enforceCheckoutRateLimit(uid) {
  const ref = db.collection("checkoutRateLimits").doc(uid);
  const now = Date.now();
  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(ref);
    const current = snapshot.data() || {};
    const windowStartedAt = Number(current.windowStartedAt || now);
    const count = now - windowStartedAt < 60000 ?
      Number(current.count || 0) : 0;
    if (count >= 6) {
      throw new HttpsError(
          "resource-exhausted",
          "تجاوزت عدد محاولات الدفع المسموح بها. حاول بعد دقيقة.",
      );
    }
    transaction.set(ref, {
      windowStartedAt: count === 0 ? now : windowStartedAt,
      count: count + 1,
      updatedAt: FieldValue.serverTimestamp(),
    });
  });
}

function validateAddress(address) {
  if (!address || typeof address !== "object" || Array.isArray(address)) {
    throw new HttpsError("invalid-argument", "عنوان التوصيل غير صالح.");
  }
  const clean = {
    label: String(address.label ?? "").trim().slice(0, 80),
    address: String(address.address ?? "").trim().slice(0, 500),
    phone: String(address.phone ?? "").trim().slice(0, 30),
    latitude: Number.isFinite(Number(address.latitude)) ?
      Number(address.latitude) : null,
    longitude: Number.isFinite(Number(address.longitude)) ?
      Number(address.longitude) : null,
  };
  if (!clean.address || !clean.phone) {
    throw new HttpsError("invalid-argument", "عنوان التوصيل ورقم الهاتف مطلوبان.");
  }
  return clean;
}

async function buildTrustedOrders(data) {
  const inputLines = data.items;
  if (!Array.isArray(inputLines) ||
      inputLines.length === 0 ||
      inputLines.length > maxCartLines) {
    throw new HttpsError("invalid-argument", "قائمة المنتجات غير صالحة.");
  }

  const quantities = new Map();
  const lineMetadata = new Map();
  for (const line of inputLines) {
    const inventoryId = typeof line?.inventoryId === "string" ?
      line.inventoryId.trim() : "";
    const quantity = Number(line?.quantity);
    if (!inventoryId || inventoryId.includes("/") ||
        !Number.isSafeInteger(quantity) ||
        quantity < 1 ||
        quantity > 50) {
      throw new HttpsError("invalid-argument", "بيانات أحد المنتجات غير صالحة.");
    }
    const totalQuantity = (quantities.get(inventoryId) || 0) + quantity;
    if (totalQuantity > 50) {
      throw new HttpsError("invalid-argument", "الكمية المطلوبة كبيرة جدًا.");
    }
    quantities.set(inventoryId, totalQuantity);
    const metadata = lineMetadata.get(inventoryId);
    const pharmacyId = typeof line?.pharmacyId === "string" ?
      line.pharmacyId.trim() : "";
    const medicineId = typeof line?.medicineId === "string" ?
      line.medicineId.trim() : "";
    if (metadata &&
        ((pharmacyId && metadata.pharmacyId !== pharmacyId) ||
         (medicineId && metadata.medicineId !== medicineId))) {
      throw new HttpsError("invalid-argument", "بيانات أحد المنتجات غير متوافقة.");
    }
    lineMetadata.set(inventoryId, {
      pharmacyId: pharmacyId || metadata?.pharmacyId || "",
      medicineId: medicineId || metadata?.medicineId || "",
    });
  }

  const address = validateAddress(data.deliveryAddress);
  const groups = new Map();
  const inventoryIds = [...quantities.keys()];
  const refs = inventoryIds.map((id) =>
    db.collection("inventory").doc(id));
  const snapshots = await db.getAll(...refs);
  const resolvedInventory = new Map();

  for (let index = 0; index < snapshots.length; index++) {
    const requestedId = inventoryIds[index];
    let snapshot = snapshots[index];
    const metadata = lineMetadata.get(requestedId);
    if (!snapshot.exists && metadata.medicineId && metadata.pharmacyId) {
      const candidates = await db.collection("inventory")
          .where("medicineId", "==", metadata.medicineId)
          .get();
      snapshot = candidates.docs.find((candidate) =>
        candidate.get("pharmacyId") === metadata.pharmacyId) || snapshot;
    }
    if (!snapshot.exists) {
      throw new HttpsError(
          "failed-precondition",
          "الدواء غير موجود في مخزون الصيدلية المسجل. حدّث المخزون قبل الدفع.",
      );
    }
    const inventory = snapshot.data();
    if (!inventory ||
        inventory.publicVisible === false ||
        inventory.isAvailable === false ||
        !Number.isSafeInteger(Number(inventory.quantity)) ||
        typeof inventory.pharmacyId !== "string" ||
        !inventory.pharmacyId ||
        (metadata.pharmacyId &&
         inventory.pharmacyId !== metadata.pharmacyId)) {
      throw new HttpsError(
          "failed-precondition",
          "أحد الأدوية لم يعد متاحًا بالكمية المطلوبة.",
      );
    }
    const current = resolvedInventory.get(snapshot.id);
    resolvedInventory.set(snapshot.id, {
      snapshot,
      quantity: (current?.quantity || 0) + quantities.get(requestedId),
    });
  }

  const medicineCatalog = await getMedicineCatalog();
  for (const {snapshot, quantity} of resolvedInventory.values()) {
    const inventory = snapshot.data();
    if (!Number.isSafeInteger(Number(inventory.quantity)) ||
        Number(inventory.quantity) < quantity) {
      throw new HttpsError(
          "failed-precondition",
          "أحد الأدوية لم يعد متاحًا بالكمية المطلوبة.",
      );
    }

    const medicineName = String(inventory.name || inventory.medicineName || "");
    const officialPrice = findOfficialMedicinePrice({
      name: medicineName,
      unitDescription: String(inventory.unitDescription || inventory.form || ""),
    }, medicineCatalog);
    if (officialPrice === null) {
      throw new HttpsError(
          "failed-precondition",
          `لم يُعثر على سعر معتمد للدواء "${medicineName}" في قاعدة الأسعار.`,
      );
    }
    const unitPriceCents = Math.round(officialPrice * 100);
    if (!Number.isSafeInteger(unitPriceCents) || unitPriceCents <= 0) {
      throw new HttpsError(
          "failed-precondition",
          "تعذر التحقق من سعر أحد الأدوية.",
      );
    }

    const pharmacyId = inventory.pharmacyId;
    const group = groups.get(pharmacyId) || {
      pharmacyId,
      items: [],
      subtotalCents: 0,
    };
    const itemSubtotalCents = unitPriceCents * quantity;
    group.items.push({
      medicineId: String(inventory.medicineId || snapshot.id),
      medicineName,
      strength: String(inventory.unitDescription || inventory.form || ""),
      quantity,
      unitPrice: unitPriceCents / 100,
      subtotal: itemSubtotalCents / 100,
    });
    group.subtotalCents += itemSubtotalCents;
    groups.set(pharmacyId, group);
  }

  const orders = [...groups.values()].map((group) => {
    const feeCents = deliveryFeeCents;
    return {
      pharmacyId: group.pharmacyId,
      items: group.items,
      totalPrice: (group.subtotalCents + feeCents) / 100,
      deliveryFee: feeCents / 100,
      deliveryAddress: address,
      status: "pending",
      rejectionReason: null,
    };
  });
  const amountCents = orders.reduce(
      (sum, order) => sum + Math.round(order.totalPrice * 100),
      0,
  );
  if (amountCents <= 0 || amountCents > 100000000) {
    throw new HttpsError("invalid-argument", "إجمالي الطلب غير صالح.");
  }
  if (!Number.isSafeInteger(Number(data.expectedAmountCents)) ||
      Number(data.expectedAmountCents) !== amountCents) {
    throw new HttpsError(
        "failed-precondition",
        "تغيرت أسعار السلة. حدّث السلة وراجع الإجمالي قبل إتمام الطلب.",
    );
  }
  return {orders, amountCents};
}

async function writeOrders(orders, customerId, paymentMethod, paymentStatus,
    transactionId = null) {
  const batch = db.batch();
  const now = FieldValue.serverTimestamp();
  const orderIds = [];
  for (const order of orders) {
    const ref = db.collection("orders").doc();
    orderIds.push(ref.id);
    batch.create(ref, {
      ...order,
      customerId,
      paymentMethod,
      paymentStatus,
      paymentTransactionId: transactionId,
      paidAt: paymentStatus === "paid" ? now : null,
      createdAt: now,
      updatedAt: now,
    });
  }
  await batch.commit();
  return orderIds;
}

exports.createCashOnDeliveryOrders = onCall(async (request) => {
  const uid = requireAuthenticatedUid(request);
  await enforceCheckoutRateLimit(uid);
  const {orders} = await buildTrustedOrders(request.data || {});
  const orderIds = await writeOrders(
      orders,
      uid,
      "cash_on_delivery",
      "unpaid",
  );
  return {orderIds};
});

exports.createPaymobIntention = onCall(
    {secrets: [paymobSecretKey]},
    async (request) => {
      const uid = requireAuthenticatedUid(request);
      await enforceCheckoutRateLimit(uid);
      const data = request.data || {};
      const paymentMethod = data.paymentMethod;
      if (paymentMethod !== "paymob_card" &&
          paymentMethod !== "paymob_wallet") {
        throw new HttpsError("invalid-argument", "وسيلة الدفع غير مدعومة.");
      }

      const {orders, amountCents} = await buildTrustedOrders(data);
      const sessionRef = db.collection("paymentSessions").doc();
      const integrationId = paymentMethod === "paymob_card" ?
        cardIntegrationId : walletIntegrationId;
      const customer = request.auth.token;
      const phone = String(data.phone || "").trim();
      if (!/^(?:\+20|0020|0)?1[0125]\d{8}$/.test(phone.replace(/[\s-]/g, ""))) {
        throw new HttpsError("invalid-argument", "رقم الهاتف المصري غير صالح.");
      }
      const displayName = String(customer.name || "Mosaed Customer")
          .trim()
          .split(/\s+/);
      const firstName = displayName.shift() || "Mosaed";
      const lastName = displayName.join(" ") || "Customer";
      const email = String(customer.email || "").trim();
      if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
        throw new HttpsError(
            "failed-precondition",
            "أضف بريدًا إلكترونيًا صحيحًا إلى حسابك قبل الدفع.",
        );
      }

      await sessionRef.create({
        customerId: uid,
        paymentMethod,
        status: "creating",
        amountCents,
        currency: "EGP",
        orders,
        createdAt: FieldValue.serverTimestamp(),
      });

      try {
        const response = await fetch("https://accept.paymob.com/v1/intention/", {
          method: "POST",
          headers: {
            "Authorization": `Token ${paymobSecretKey.value()}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            amount: amountCents,
            currency: "EGP",
            payment_methods: [integrationId],
            special_reference: sessionRef.id,
            billing_data: {
              first_name: firstName,
              last_name: lastName,
              email,
              phone_number: phone,
              apartment: "NA",
              floor: "NA",
              street: "NA",
              building: "NA",
              shipping_method: "NA",
              postal_code: "NA",
              city: "Cairo",
              country: "EG",
              state: "Cairo",
            },
            customer: {
              first_name: firstName,
              last_name: lastName,
              email,
              phone,
            },
            notification_url:
              `https://${process.env.FUNCTION_REGION || "us-central1"}-` +
              `${process.env.GCLOUD_PROJECT}.cloudfunctions.net/paymobWebhook`,
            items: orders.flatMap((order) => order.items.map((item) => ({
              name: item.medicineName || item.medicineId,
              amount: Math.round(item.unitPrice * 100),
              description: item.strength || item.medicineName || item.medicineId,
              quantity: item.quantity,
            }))),
          }),
          signal: AbortSignal.timeout(15000),
        });
        const result = await response.json();
        if (!response.ok ||
            typeof result.client_secret !== "string" ||
            !Number.isSafeInteger(Number(result.intention_order_id))) {
          throw new Error("Paymob did not create a checkout intention.");
        }

        const checkoutUrl = new URL(
            "https://accept.paymob.com/unifiedcheckout/",
        );
        checkoutUrl.searchParams.set("publicKey", paymobPublicKey.value());
        checkoutUrl.searchParams.set("clientSecret", result.client_secret);
        await sessionRef.update({
          status: "pending",
          paymobIntentionId: String(result.id || ""),
          paymobOrderId: Number(result.intention_order_id),
          updatedAt: FieldValue.serverTimestamp(),
        });
        return {
          sessionId: sessionRef.id,
          checkoutUrl: checkoutUrl.toString(),
          amountCents,
        };
      } catch (error) {
        await sessionRef.update({
          status: "failed",
          failureReason: "Unable to initialize the payment provider.",
          updatedAt: FieldValue.serverTimestamp(),
        });
        console.error("Paymob intention initialization failed", error.message);
        throw new HttpsError(
            "unavailable",
            "تعذر بدء الدفع عبر Paymob. لم يتم إنشاء الطلب.",
        );
      }
    },
);

exports.paymobWebhook = onRequest(
    {secrets: [paymobHmacSecret]},
    async (request, response) => {
      const object = request.body?.obj;
      const signature = request.query.hmac || request.body?.hmac;
      if (!object ||
          !isValidPaymobHmac(
              object,
              String(signature || ""),
              paymobHmacSecret.value(),
          )) {
        response.status(401).send("Invalid signature");
        return;
      }

      const sessionId = String(
          object.order?.merchant_order_id || object.special_reference || "",
      );
      if (!sessionId) {
        response.status(400).send("Missing payment reference");
        return;
      }

      const sessionRef = db.collection("paymentSessions").doc(sessionId);
      try {
        await db.runTransaction(async (transaction) => {
          const sessionSnapshot = await transaction.get(sessionRef);
          if (!sessionSnapshot.exists) {
            throw new Error("Unknown payment session");
          }
          const session = sessionSnapshot.data();
          // Paymob's HMAC omits merchant_order_id; bind it to signed order.id.
          if (!isExpectedPaymobPayment(object, session)) {
            throw new Error("Paymob integration or intention order mismatch");
          }
          if (session.status === "paid" ||
              session.status === "refund_processing" ||
              session.status === "refund_pending" ||
              session.status === "refunded") {
            if (object.is_refunded !== true ||
                String(object.id) !== session.transactionId ||
                (session.status !== "paid" &&
                 session.status !== "refund_processing" &&
                 session.status !== "refund_pending")) {
              return;
            }
            if (String(object.currency).toUpperCase() !== session.currency) {
              throw new Error("Paymob refund currency mismatch");
            }
            const orderRefs = session.orderIds.map((id) =>
              db.collection("orders").doc(id));
            const orderSnapshots = await Promise.all(
                orderRefs.map((ref) => transaction.get(ref)),
            );
            const refundRef = db.collection("refundRequests")
                .doc(session.transactionId);
            const refundSnapshot = await transaction.get(refundRef);
            for (let index = 0; index < orderRefs.length; index++) {
              if (orderSnapshots[index].exists) {
                transaction.update(orderRefs[index], {
                  paymentStatus: "refunded",
                  updatedAt: FieldValue.serverTimestamp(),
                });
              }
            }
            transaction.update(sessionRef, {
              status: "refunded",
              updatedAt: FieldValue.serverTimestamp(),
            });
            if (refundSnapshot.exists) {
              transaction.update(refundRef, {
                status: "refunded",
                updatedAt: FieldValue.serverTimestamp(),
              });
            }
            return;
          }
          if (session.status !== "pending") {
            throw new Error("Payment session is not ready");
          }
          if (String(object.currency).toUpperCase() !== session.currency ||
              Number(object.amount_cents) !== session.amountCents) {
            throw new Error("Paymob amount or currency mismatch");
          }

          if (object.success === true && object.pending === false) {
            const transactionId = String(object.id);
            const orderRefs = session.orders.map(() =>
              db.collection("orders").doc());
            const orderIds = orderRefs.map((ref) => ref.id);
            for (let index = 0; index < orderRefs.length; index++) {
              const order = session.orders[index];
              transaction.create(orderRefs[index], {
                ...order,
                customerId: session.customerId,
                paymentMethod: session.paymentMethod,
                paymentStatus: "paid",
                paymentTransactionId: transactionId,
                paymentSessionId: sessionRef.id,
                paidAt: FieldValue.serverTimestamp(),
                createdAt: FieldValue.serverTimestamp(),
                updatedAt: FieldValue.serverTimestamp(),
              });
            }
            transaction.update(sessionRef, {
              status: "paid",
              transactionId,
              orderIds,
              paidAt: FieldValue.serverTimestamp(),
              updatedAt: FieldValue.serverTimestamp(),
            });
          } else if (object.success === false && object.pending === false) {
            transaction.update(sessionRef, {
              status: "failed",
              updatedAt: FieldValue.serverTimestamp(),
            });
          }
        });
        response.status(200).send("OK");
      } catch (error) {
        console.error("Paymob webhook rejected", error.message);
        response.status(503).send("Payment callback could not be processed");
      }
    },
);

exports.refundPaymobTransaction = onCall(
    {secrets: [paymobSecretKey]},
    async (request) => {
      const uid = requireAuthenticatedUid(request);
      const transactionId = String(request.data?.transactionId || "").trim();
      if (!/^\d+$/.test(transactionId)) {
        throw new HttpsError("invalid-argument", "رقم المعاملة غير صالح.");
      }

      const candidates = await db.collection("orders")
          .where("paymentTransactionId", "==", transactionId)
          .get();
      const ownedPaidOrders = candidates.docs.filter((doc) =>
        doc.get("customerId") === uid && doc.get("paymentStatus") === "paid");
      if (ownedPaidOrders.length === 0) {
        throw new HttpsError(
            "failed-precondition",
            "لا توجد معاملة مدفوعة قابلة للاسترداد.",
        );
      }
      const sessionId = ownedPaidOrders[0].get("paymentSessionId");
      if (!sessionId ||
        ownedPaidOrders.some((doc) =>
          doc.get("paymentSessionId") !== sessionId)) {
        throw new HttpsError(
          "failed-precondition",
          "تعذر التحقق من جلسة الدفع المرتبطة بالمعاملة.",
        );
      }
      const amountCents = ownedPaidOrders.reduce(
          (sum, doc) => sum + Math.round(Number(doc.get("totalPrice")) * 100),
          0,
      );
      const refundRef = db.collection("refundRequests").doc(transactionId);
      const sessionRef = db.collection("paymentSessions").doc(sessionId);
      await db.runTransaction(async (transaction) => {
        const refundSnapshot = await transaction.get(refundRef);
        if (refundSnapshot.exists &&
          refundSnapshot.get("status") !== "failed") {
            throw new HttpsError(
                "failed-precondition",
                "طلب الاسترداد قيد المعالجة بالفعل.",
            );
        }
        const [sessionSnapshot, ...currentOrders] = await Promise.all([
        transaction.get(sessionRef),
        ...ownedPaidOrders.map((doc) => transaction.get(doc.ref)),
        ]);
        if (!sessionSnapshot.exists ||
          sessionSnapshot.get("status") !== "paid" ||
          String(sessionSnapshot.get("transactionId")) !== transactionId) {
        throw new HttpsError(
                "failed-precondition",
                "تغيرت حالة جلسة الدفع. حدّث الطلب وحاول مرة أخرى.",
        );
        }
        if (currentOrders.some((doc) =>
        !doc.exists || doc.get("paymentStatus") !== "paid")) {
        throw new HttpsError(
                "failed-precondition",
                "تغيرت حالة الدفع. حدّث الطلب وحاول مرة أخرى.",
        );
        }
        for (const doc of ownedPaidOrders) {
        transaction.update(doc.ref, {
          paymentStatus: "refund_processing",
          updatedAt: FieldValue.serverTimestamp(),
        });
        }
        transaction.update(sessionRef, {
        status: "refund_processing",
        updatedAt: FieldValue.serverTimestamp(),
        });
        transaction.set(refundRef, {
        customerId: uid,
        transactionId,
        status: "processing",
        amountCents,
        orderIds: ownedPaidOrders.map((doc) => doc.id),
        updatedAt: FieldValue.serverTimestamp(),
        });
      });

      const response = await fetch(
          "https://accept.paymob.com/api/acceptance/void_refund/refund",
          {
            method: "POST",
            headers: {
              "Authorization": `Token ${paymobSecretKey.value()}`,
              "Content-Type": "application/json",
            },
            body: JSON.stringify({
              transaction_id: transactionId,
              amount_cents: amountCents,
            }),
            signal: AbortSignal.timeout(15000),
          },
      );
      if (!response.ok) {
        throw new HttpsError(
            "unavailable",
            "تعذر التحقق من نتيجة الاسترداد. لا تعِد المحاولة؛ تواصل مع الدعم.",
        );
      }
      const result = await response.json();
      if (result.success === false) {
        const alreadyRefunded = await db.runTransaction(async (transaction) => {
          const [refundSnapshot, sessionSnapshot, ...currentOrders] =
              await Promise.all([
                transaction.get(refundRef),
                transaction.get(sessionRef),
                ...ownedPaidOrders.map((doc) => transaction.get(doc.ref)),
              ]);
          if (!refundSnapshot.exists ||
              refundSnapshot.get("status") !== "processing" ||
              !sessionSnapshot.exists ||
              sessionSnapshot.get("status") !== "refund_processing") {
            return refundSnapshot.exists &&
              refundSnapshot.get("status") === "refunded";
          }
          for (let index = 0; index < ownedPaidOrders.length; index++) {
            if (currentOrders[index].exists &&
                currentOrders[index].get("paymentStatus") ===
                  "refund_processing") {
              transaction.update(ownedPaidOrders[index].ref, {
                paymentStatus: "paid",
                updatedAt: FieldValue.serverTimestamp(),
              });
            }
          }
          transaction.update(sessionRef, {
            status: "paid",
            updatedAt: FieldValue.serverTimestamp(),
          });
          transaction.update(refundRef, {
            status: "failed",
            updatedAt: FieldValue.serverTimestamp(),
          });
          return false;
        });
        if (alreadyRefunded) {
          return {success: true, message: "تم استرداد المبلغ بنجاح."};
        }
        throw new HttpsError("failed-precondition", "رفض Paymob طلب الاسترداد.");
      }
      if (result.success !== true) {
        throw new HttpsError(
            "unavailable",
            "تعذر التحقق من نتيجة الاسترداد. لا تعِد المحاولة؛ تواصل مع الدعم.",
        );
      }
      await db.runTransaction(async (transaction) => {
        const [refundSnapshot, sessionSnapshot, ...currentOrders] =
            await Promise.all([
              transaction.get(refundRef),
              transaction.get(sessionRef),
              ...ownedPaidOrders.map((doc) => transaction.get(doc.ref)),
            ]);
        if ((refundSnapshot.exists &&
             refundSnapshot.get("status") === "refunded") ||
            (sessionSnapshot.exists &&
             sessionSnapshot.get("status") === "refunded")) {
          return;
        }
        if (!refundSnapshot.exists ||
            refundSnapshot.get("status") !== "processing" ||
            !sessionSnapshot.exists ||
            sessionSnapshot.get("status") !== "refund_processing" ||
            currentOrders.some((doc) =>
              !doc.exists ||
              (doc.get("paymentStatus") !== "refund_processing" &&
               doc.get("paymentStatus") !== "refunded"))) {
          throw new HttpsError(
              "failed-precondition",
              "تغيرت حالة الاسترداد أثناء المعالجة.",
          );
        }
        for (let index = 0; index < ownedPaidOrders.length; index++) {
          if (currentOrders[index].get("paymentStatus") ===
              "refund_processing") {
            transaction.update(ownedPaidOrders[index].ref, {
              paymentStatus: "refund_pending",
              updatedAt: FieldValue.serverTimestamp(),
            });
          }
        }
        transaction.update(sessionRef, {
          status: "refund_pending",
          updatedAt: FieldValue.serverTimestamp(),
        });
        transaction.update(refundRef, {
          status: "refund_pending",
          updatedAt: FieldValue.serverTimestamp(),
        });
      });
      return {success: true, message: "تم إرسال طلب الاسترداد إلى Paymob."};
    },
);

module.exports.isValidPaymobHmac = isValidPaymobHmac;
module.exports.isExpectedPaymobPayment = isExpectedPaymobPayment;
module.exports.findOfficialMedicinePrice = findOfficialMedicinePrice;

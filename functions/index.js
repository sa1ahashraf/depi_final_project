const {initializeApp} = require("firebase-admin/app");
const {FieldValue, getFirestore} = require("firebase-admin/firestore");
const {onDocumentUpdated} = require("firebase-functions/v2/firestore");
const {HttpsError, onCall} = require("firebase-functions/v2/https");

initializeApp();

const db = getFirestore();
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

function getReservedQuantity(inventory) {
  const reserved = Number(inventory.reservedQuantity || 0);
  return Number.isSafeInteger(reserved) && reserved >= 0 ? reserved : null;
}

function getAvailableStock(inventory) {
  const quantity = Number(inventory.quantity);
  const reserved = getReservedQuantity(inventory);
  if (!Number.isSafeInteger(quantity) || quantity < 0 || reserved === null) {
    return null;
  }
  return Math.max(0, quantity - reserved);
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
    const available = getAvailableStock(inventory);
    if (available === null ||
        available < (current?.quantity || 0) + quantities.get(requestedId)) {
      throw new HttpsError(
          "failed-precondition",
          "أحد الأدوية لم يعد متاحًا بالكمية المطلوبة.",
      );
    }
    resolvedInventory.set(snapshot.id, {
      snapshot,
      quantity: (current?.quantity || 0) + quantities.get(requestedId),
    });
  }

  const medicineCatalog = await getMedicineCatalog();
  for (const {snapshot, quantity} of resolvedInventory.values()) {
    const inventory = snapshot.data();
    if (getAvailableStock(inventory) === null ||
        getAvailableStock(inventory) < quantity) {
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
  const inventoryLines = [...resolvedInventory.entries()].map(
      ([inventoryId, {snapshot, quantity}]) => ({
        inventoryId,
        pharmacyId: snapshot.get("pharmacyId"),
        quantity,
      }),
  );
  return {orders, amountCents, inventoryLines};
}

exports.updateCashOnDeliveryInventory = onDocumentUpdated(
    "orders/{orderId}",
    async (event) => {
      const before = event.data?.before.data();
      const after = event.data?.after.data();
      if (!before || !after ||
          before.status === after.status ||
          after.paymentMethod !== "cash_on_delivery" ||
          after.paymentStatus !== "unpaid" ||
          before.inventoryReservationState !== "reserved" ||
          !["completed", "cancelled", "rejected"].includes(after.status)) {
        return;
      }

      const orderRef = event.data.after.ref;
      const lines = Array.isArray(after.inventoryLines) ?
        after.inventoryLines : [];
      const inventoryRefs = lines.map((line) =>
        db.collection("inventory").doc(line.inventoryId));
      await db.runTransaction(async (transaction) => {
        const orderSnapshot = await transaction.get(orderRef);
        if (!orderSnapshot.exists ||
            orderSnapshot.get("inventoryReservationState") !== "reserved" ||
            orderSnapshot.get("paymentMethod") !== "cash_on_delivery" ||
            orderSnapshot.get("paymentStatus") !== "unpaid") {
          return;
        }
        const snapshots = await Promise.all(
            inventoryRefs.map((ref) => transaction.get(ref)),
        );
        for (let index = 0; index < lines.length; index++) {
          const inventory = snapshots[index].data();
          if (!snapshots[index].exists ||
              getReservedQuantity(inventory) === null ||
              getReservedQuantity(inventory) < lines[index].quantity ||
              (after.status === "completed" &&
               Number(inventory.quantity) < lines[index].quantity)) {
            throw new Error("COD inventory reservation is inconsistent.");
          }
        }
        for (let index = 0; index < lines.length; index++) {
          const inventory = snapshots[index].data();
          const quantity = Number(inventory.quantity) -
            (after.status === "completed" ? lines[index].quantity : 0);
          const reservedQuantity =
            getReservedQuantity(inventory) - lines[index].quantity;
          transaction.update(inventoryRefs[index], {
            quantity,
            reservedQuantity,
            isAvailable: quantity > reservedQuantity,
            updatedAt: FieldValue.serverTimestamp(),
          });
        }
        transaction.update(orderRef, {
          inventoryReservationState:
            after.status === "completed" ? "consumed" : "released",
          ...(after.status === "completed" ? {
            paymentStatus: "paid",
            paidAt: FieldValue.serverTimestamp(),
          } : {}),
          updatedAt: FieldValue.serverTimestamp(),
        });
      });
    },
);

function validateOrderId(value) {
  const orderId = typeof value === "string" ? value.trim() : "";
  if (!orderId || orderId.includes("/") || orderId.length > 1500) {
    throw new HttpsError("invalid-argument", "A valid orderId is required.");
  }
  return orderId;
}

function validatePharmacyReviewInput(data) {
  const orderId = validateOrderId(data?.orderId);
  if (!Number.isInteger(data?.rating) || data.rating < 1 || data.rating > 5) {
    throw new HttpsError("invalid-argument", "Rating must be an integer from 1 to 5.");
  }
  if (typeof data?.comment !== "string") {
    throw new HttpsError("invalid-argument", "Comment must be a string.");
  }
  const comment = data.comment.trim();
  if (comment.length > 1000) {
    throw new HttpsError("invalid-argument", "Comment must not exceed 1000 characters.");
  }
  return {orderId, rating: data.rating, comment};
}

function getUpdatedRatingAggregate(pharmacy, rating) {
  const keys = ["ratingTotal", "ratingCount", "ratingAverage"];
  const present = keys.filter((key) =>
    Object.prototype.hasOwnProperty.call(pharmacy, key));
  let ratingTotal = 0;
  let ratingCount = 0;
  let ratingAverage = 0;

  if (present.length !== 0) {
    if (present.length !== keys.length ||
        !Number.isSafeInteger(pharmacy.ratingTotal) ||
        pharmacy.ratingTotal < 0 ||
        !Number.isSafeInteger(pharmacy.ratingCount) ||
        pharmacy.ratingCount < 0 ||
        typeof pharmacy.ratingAverage !== "number" ||
        !Number.isFinite(pharmacy.ratingAverage) ||
        pharmacy.ratingAverage < 0 ||
        pharmacy.ratingAverage > 5) {
      throw new Error("Pharmacy rating aggregate is corrupted.");
    }
    ratingTotal = pharmacy.ratingTotal;
    ratingCount = pharmacy.ratingCount;
    ratingAverage = pharmacy.ratingAverage;
    if ((ratingCount === 0 &&
         (ratingTotal !== 0 || ratingAverage !== 0)) ||
        (ratingCount > 0 &&
         (ratingTotal < ratingCount ||
          ratingTotal > ratingCount * 5 ||
          Math.abs(ratingAverage -
            Math.round(ratingTotal / ratingCount * 100) / 100) > 1e-9))) {
      throw new Error("Pharmacy rating aggregate is corrupted.");
    }
  }

  ratingTotal += rating;
  ratingCount += 1;
  return {
    ratingTotal,
    ratingCount,
    ratingAverage: Math.round(ratingTotal / ratingCount * 100) / 100,
  };
}

exports.requestOrderReturn = onCall(async (request) => {
  const uid = requireAuthenticatedUid(request);
  const orderId = validateOrderId(request.data?.orderId);
  const reason = typeof request.data?.reason === "string" ?
    request.data.reason.trim() : "";
  if (!reason || reason.length > 500) {
    throw new HttpsError(
        "invalid-argument",
        "Return reason must be between 1 and 500 characters.",
    );
  }
  const orderRef = db.collection("orders").doc(orderId);
  const returnRef = db.collection("returnRequests").doc(orderId);

  await db.runTransaction(async (transaction) => {
    const [orderSnapshot, returnSnapshot] = await Promise.all([
      transaction.get(orderRef),
      transaction.get(returnRef),
    ]);
    if (!orderSnapshot.exists || orderSnapshot.get("customerId") !== uid) {
      throw new HttpsError("not-found", "Order not found.");
    }
    if (orderSnapshot.get("status") !== "completed") {
      throw new HttpsError("failed-precondition", "Only completed orders can be returned.");
    }
    if (returnSnapshot.exists) {
      throw new HttpsError("already-exists", "A return request already exists for this order.");
    }
    transaction.create(returnRef, {
      orderId,
      customerId: uid,
      pharmacyId: orderSnapshot.get("pharmacyId"),
      reason,
      status: "pending",
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
  });
  return {success: true, returnRequestId: orderId};
});

exports.submitPharmacyReview = onCall(async (request) => {
  const uid = requireAuthenticatedUid(request);
  const {orderId, rating, comment} =
    validatePharmacyReviewInput(request.data || {});
  const orderRef = db.collection("orders").doc(orderId);

  await db.runTransaction(async (transaction) => {
    const orderSnapshot = await transaction.get(orderRef);
    if (!orderSnapshot.exists || orderSnapshot.get("customerId") !== uid) {
      throw new HttpsError("not-found", "Order not found.");
    }
    if (orderSnapshot.get("status") !== "completed") {
      throw new HttpsError("failed-precondition", "Only completed orders can be reviewed.");
    }
    const pharmacyId = orderSnapshot.get("pharmacyId");
    if (typeof pharmacyId !== "string" || !pharmacyId || pharmacyId.includes("/")) {
      throw new HttpsError("failed-precondition", "Order pharmacy data is invalid.");
    }
    const pharmacyRef = db.collection("pharmacies").doc(pharmacyId);
    const reviewRef = pharmacyRef.collection("reviews").doc(orderId);
    const [pharmacySnapshot, reviewSnapshot] = await Promise.all([
      transaction.get(pharmacyRef),
      transaction.get(reviewRef),
    ]);
    if (!pharmacySnapshot.exists) {
      throw new HttpsError("failed-precondition", "Order pharmacy was not found.");
    }
    if (reviewSnapshot.exists) {
      throw new HttpsError("already-exists", "A review already exists for this order.");
    }

    let aggregate;
    try {
      aggregate = getUpdatedRatingAggregate(pharmacySnapshot.data(), rating);
    } catch (error) {
      throw new HttpsError("failed-precondition", error.message);
    }
    transaction.create(reviewRef, {
      orderId,
      pharmacyId,
      customerId: uid,
      rating,
      comment,
      createdAt: FieldValue.serverTimestamp(),
    });
    transaction.update(pharmacyRef, aggregate);
  });
  return {success: true};
});

module.exports.getAvailableStock = getAvailableStock;
module.exports.findOfficialMedicinePrice = findOfficialMedicinePrice;
module.exports.validatePharmacyReviewInput = validatePharmacyReviewInput;
module.exports.getUpdatedRatingAggregate = getUpdatedRatingAggregate;

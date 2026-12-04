const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const test = require("node:test");
const {
  findOfficialMedicinePrice,
  getAvailableStock,
  isExpectedPaymobPayment,
  isValidPaymobHmac,
} = require("../index");

test("matches the official medicine price using strength and package size", () => {
  const catalog = [
    {
      commercial_name_en: "PANADOL EXTRA 24 F.C. TABS.",
      price_egp: 54,
    },
    {
      commercial_name_en: "PANADOL EXTRA 48 F.C. TABS.",
      price_egp: 108,
    },
    {
      commercial_name_en: "PANADOL EXTRA OPTIZORB 24 F.C. TABS.",
      price_egp: 58,
    },
    {
      commercial_name_en: "CONGESTAL 20 TABS.",
      price_egp: 50,
    },
  ];

  assert.equal(
      findOfficialMedicinePrice(
          {name: "Panadol Extra", unitDescription: "24 قرص"},
          catalog,
      ),
      54,
  );
  assert.equal(
      findOfficialMedicinePrice(
          {name: "Congestal Tablets", unitDescription: "20 قرص"},
          catalog,
      ),
      50,
  );
});

test("validates the Paymob transaction HMAC and rejects modified payloads", () => {
  const secret = "test-hmac-secret";
  const object = {
    amount_cents: 5000,
    created_at: "2026-12-03T08:00:00.000Z",
    currency: "EGP",
    error_occured: false,
    has_parent_transaction: false,
    id: 1001,
    integration_id: 6086649,
    is_3d_secure: true,
    is_auth: false,
    is_capture: false,
    is_refunded: false,
    is_standalone_payment: true,
    is_voided: false,
    order: {id: 2001},
    owner: 3001,
    pending: false,
    source_data: {pan: "1234", sub_type: "card", type: "card"},
    success: true,
  };
  const fields = [
    "amount_cents", "created_at", "currency", "error_occured",
    "has_parent_transaction", "id", "integration_id", "is_3d_secure",
    "is_auth", "is_capture", "is_refunded", "is_standalone_payment",
    "is_voided", "order.id", "owner", "pending", "source_data.pan",
    "source_data.sub_type", "source_data.type", "success",
  ];
  const valueAt = (path) => path.split(".").reduce((value, key) => value[key], object);
  const message = fields.map((field) => String(valueAt(field))).join("");
  const signature = crypto.createHmac("sha512", secret).update(message).digest("hex");

  assert.equal(isValidPaymobHmac(object, signature, secret), true);
  assert.equal(isValidPaymobHmac({...object, amount_cents: 1}, signature, secret), false);
  assert.equal(isValidPaymobHmac(object, "invalid", secret), false);
  assert.equal(
      isValidPaymobHmac(
          {...object, order: {...object.order, merchant_order_id: "forged"}},
          signature,
          secret,
      ),
      true,
  );
  assert.equal(
      isExpectedPaymobPayment(object, {
        paymentMethod: "paymob_card",
        paymobOrderId: 2001,
      }),
      true,
  );
  assert.equal(
      isExpectedPaymobPayment(
          {...object, order: {...object.order, merchant_order_id: "forged"}},
          {
            paymentMethod: "paymob_card",
            paymobOrderId: 2001,
          },
      ),
      true,
  );
  assert.equal(
      isExpectedPaymobPayment(
          {
            ...object,
            order: {
              ...object.order,
              id: 9999,
              merchant_order_id: "forged-session",
            },
          },
          {
            paymentMethod: "paymob_card",
            paymobOrderId: 2001,
          },
      ),
      false,
  );
  assert.equal(
      isExpectedPaymobPayment(
          {...object, integration_id: 6090063},
          {
            paymentMethod: "paymob_card",
            paymobOrderId: 2001,
          },
      ),
      false,
  );
});

test("available inventory excludes active payment reservations", () => {
  assert.equal(getAvailableStock({quantity: 8, reservedQuantity: 3}), 5);
  assert.equal(getAvailableStock({quantity: 3, reservedQuantity: 3}), 0);
  assert.equal(getAvailableStock({quantity: 3}), 3);
  assert.equal(getAvailableStock({quantity: -1}), null);
  assert.equal(getAvailableStock({quantity: 3, reservedQuantity: -1}), null);
});

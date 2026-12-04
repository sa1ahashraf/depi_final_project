const assert = require("node:assert/strict");
const test = require("node:test");
const {
  findOfficialMedicinePrice,
  getAvailableStock,
  getUpdatedRatingAggregate,
  validatePharmacyReviewInput,
} = require("../index");

test("matches official medicine pricing using strength and package size", () => {
  const catalog = [
    {commercial_name_en: "PANADOL EXTRA 24 F.C. TABS.", price_egp: 54},
    {commercial_name_en: "PANADOL EXTRA 48 F.C. TABS.", price_egp: 108},
    {commercial_name_en: "PANADOL EXTRA OPTIZORB 24 F.C. TABS.", price_egp: 58},
    {commercial_name_en: "CONGESTAL 20 TABS.", price_egp: 50},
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
  assert.equal(getAvailableStock({quantity: 8, reservedQuantity: 3}), 5);
  assert.equal(getAvailableStock({quantity: 3, reservedQuantity: 3}), 0);
  assert.equal(getAvailableStock({quantity: 3}), 3);
  assert.equal(getAvailableStock({quantity: -1}), null);
  assert.equal(getAvailableStock({quantity: 3, reservedQuantity: -1}), null);
});

test("validates and normalizes pharmacy review input", () => {
  assert.deepEqual(
      validatePharmacyReviewInput({
        orderId: "  order-1 ",
        rating: 5,
        comment: "  Good service  ",
      }),
      {orderId: "order-1", rating: 5, comment: "Good service"},
  );
  assert.deepEqual(
      validatePharmacyReviewInput({
        orderId: "order-2",
        rating: 1,
        comment: ` ${"x".repeat(1000)} `,
      }).comment,
      "x".repeat(1000),
  );
  for (const data of [
    {orderId: "order", rating: 0, comment: ""},
    {orderId: "order", rating: 5.5, comment: ""},
    {orderId: "order", rating: "5", comment: ""},
    {orderId: "order", rating: 3, comment: "x".repeat(1001)},
    {orderId: "bad/id", rating: 3, comment: ""},
  ]) {
    assert.throws(() => validatePharmacyReviewInput(data), {
      code: "invalid-argument",
    });
  }
});

test("updates validated pharmacy rating aggregates", () => {
  assert.deepEqual(
      getUpdatedRatingAggregate({}, 5),
      {ratingTotal: 5, ratingCount: 1, ratingAverage: 5},
  );
  assert.deepEqual(
      getUpdatedRatingAggregate({
        ratingTotal: 8,
        ratingCount: 2,
        ratingAverage: 4,
      }, 5),
      {ratingTotal: 13, ratingCount: 3, ratingAverage: 4.33},
  );

  for (const pharmacy of [
    {ratingTotal: 5},
    {ratingTotal: -1, ratingCount: 1, ratingAverage: -1},
    {ratingTotal: 10, ratingCount: 1, ratingAverage: 5},
    {ratingTotal: 4, ratingCount: 2, ratingAverage: 5},
    {ratingTotal: 0, ratingCount: 0, ratingAverage: 1},
  ]) {
    assert.throws(() => getUpdatedRatingAggregate(pharmacy, 4), /corrupted/);
  }
});

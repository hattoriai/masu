import { test } from "node:test";
import assert from "node:assert/strict";
import { copyText, formatter, manyFormatter } from "../src/format";

test("numbers are grouped in the locale", () => {
  assert.equal(formatter("integer", "en-US")(1234567), "1,234,567");
  assert.equal(formatter("integer", "de-DE")(1234567), "1.234.567");
  assert.equal(formatter("number", "en-US")(0.1 + 0.2), "0.3");
  assert.equal(formatter("number", "en-US")(null), "");
});

test("decimals keep the digits the server sent", () => {
  const format = formatter("decimal", "en-US");
  assert.equal(format("120.50"), "120.50");
  assert.equal(format("-3.250"), "-3.250");
  assert.equal(format("1234"), "1,234");
  assert.equal(format("12345678901234567890.12"), "12,345,678,901,234,567,890.12");
  assert.equal(format("n/a"), "n/a");
});

test("dates do not move with the time zone, datetimes without one are read as written", () => {
  assert.equal(formatter("date", "en-US")("2026-10-17"), "Oct 17, 2026");
  assert.equal(formatter("date", "en-GB")("1815-12-10"), "10 Dec 1815");
  assert.equal(formatter("datetime", "en-US")("2026-10-17T09:05:00"), "Oct 17, 2026, 9:05 AM");
  assert.equal(formatter("time", "en-GB")("14:30:00"), "14:30");
  assert.equal(formatter("date", "en-US")("not a date"), "not a date");
});

test("booleans show a check mark, and copy as TRUE and FALSE", () => {
  assert.equal(formatter("boolean", "en")(true), "✓");
  assert.equal(formatter("boolean", "en")(false), "");
  assert.equal(copyText(true), "TRUE");
  assert.equal(copyText(false), "FALSE");
  assert.equal(copyText(null), "");
  assert.equal(copyText(12.5), "12.5");
});

test("a raw column shows its values as the server sends them, whatever the locale", () => {
  assert.equal(formatter("integer", "en-US", null, true)(12345), "12345");
  assert.equal(formatter("datetime", "fr-FR", null, true)("2026-10-18T08:00:00Z"), "2026-10-18T08:00:00Z");
  assert.equal(formatter("decimal", "de-DE", 2, true)("12.50"), "12.50");
  assert.equal(formatter("boolean", "en-US", null, true)(true), "true");
  assert.equal(formatter("text", "en-US", null, true)(null), "");
});

test("a column of many values shows and copies each value, apart", () => {
  const format = manyFormatter(formatter("integer", "en-US"));
  assert.equal(format([1200, 3] as never), "1,200, 3");
  assert.equal(format([] as never), "");
  assert.equal(format(5), "5");
  assert.equal(copyText(["gift", "bulk"] as never), "gift, bulk");
});

test("money shows in its currency, with its digits unless the column has decimals", () => {
  const yen = formatter("decimal", "en-US", null, false, { style: "currency", currency: "JPY" });
  assert.equal(yen("1200000"), "¥1,200,000");
  assert.equal(yen("1200000.00"), "¥1,200,000");
  assert.equal(yen(1500), "¥1,500");
  assert.equal(yen(null), "");
  assert.equal(yen("n/a"), "n/a");
  const euros = formatter("number", "de-DE", null, false, { style: "currency", currency: "EUR" });
  assert.equal(euros(1234.5), "1.234,50 €");
  const code = formatter("integer", "en-US", null, false, { style: "currency", currency: "USD", currencyDisplay: "code" });
  assert.equal(code(12), "USD 12.00");
  const whole = formatter("decimal", "en-US", 0, false, { style: "currency", currency: "USD" });
  assert.equal(whole("12.40"), "$12");
});

test("a percentage keeps the digits of its value unless the column has decimals", () => {
  const share = formatter("number", "en-US", null, false, { style: "percent" });
  assert.equal(share(0.125), "12.5%");
  assert.equal(share(1), "100%");
  assert.equal(share(0.1 + 0.2), "30%");
  const exact = formatter("decimal", "en-US", null, false, { style: "percent" });
  assert.equal(exact("0.125"), "12.5%");
  assert.equal(exact("0.50"), "50%");
  assert.equal(exact("2"), "200%");
  assert.equal(formatter("decimal", "fr-FR", 1, false, { style: "percent" })("0.1234"), "12,3 %");
});

test("a unit keeps the digits of its value, and a percent unit is the value as it is", () => {
  const progress = formatter("integer", "en-US", null, false, { style: "unit", unit: "percent" });
  assert.equal(progress(50), "50%");
  assert.equal(progress(null), "");
  const weight = formatter("number", "en-US", null, false, { style: "unit", unit: "kilogram" });
  assert.equal(weight(12.25), "12.25 kg");
  const exact = formatter("decimal", "en-US", null, false, { style: "unit", unit: "kilogram", unitDisplay: "long" });
  assert.equal(exact("12.50"), "12.50 kilograms");
  assert.equal(exact("3"), "3 kilograms");
  assert.equal(formatter("number", "en-US", 1, false, { style: "unit", unit: "percent" })(12.34), "12.3%");
  assert.equal(formatter("number", "en-US", null, false, { style: "unit", unit: "kilometer-per-hour" })(90), "90 km/h");
  // A unit the browser does not know: the number, plain.
  assert.equal(formatter("number", "en-US", null, false, { style: "unit", unit: "smoots" })(1234.5), "1,234.5");
});

test("a raw column, or one that is not of numbers, does not use a format", () => {
  const style = { style: "currency", currency: "JPY" } as const;
  assert.equal(formatter("decimal", "en-US", null, true, style)("1200000"), "1200000");
  assert.equal(formatter("text", "en-US", null, false, style)("1200000"), "1200000");
});

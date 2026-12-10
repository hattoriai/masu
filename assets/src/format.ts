// How a cell shows its value, in the grid's locale: numbers grouped,
// decimals with the digits the server sent, dates and times in the
// locale's words. A value that does not read as its type shows as it is.
// The text that a copy gives is the value itself, not the formatted one,
// so that a spreadsheet reads numbers and dates as numbers and dates.

import type { CellValue, ColumnType, NumberStyle } from "./types";

export type Formatter = (value: CellValue) => string;

const ISO_DATE = /^(-?\d{4,})-(\d{2})-(\d{2})$/;
const ISO_TIME = /^(\d{2}):(\d{2})(?::(\d{2})(?:\.(\d+))?)?$/;
const ZONED = /(Z|[+-]\d{2}:?\d{2})$/;

const NUMERIC = /^-?\d+(\.\d+)?$/;

export function formatter(
  type: ColumnType,
  locale: string | undefined,
  decimals?: number | null,
  raw = false,
  style?: NumberStyle | null,
): Formatter {
  // A raw column shows its values as the server sends them.
  if (raw) return plain;
  // Money, a percentage or a unit (`format` on a column of numbers).
  if (style && (type === "integer" || type === "number" || type === "decimal")) {
    const styled = styledFormatter(locale, decimals, style);
    // A unit the browser does not know: the number, plain.
    if (styled) return styled;
    return formatter(type, locale, decimals, false, null);
  }
  // A column of `decimals` digits shows them all, whatever the value has.
  if ((type === "decimal" || type === "number") && typeof decimals === "number") {
    const nf = new Intl.NumberFormat(locale, { minimumFractionDigits: decimals, maximumFractionDigits: decimals });
    return (value) => {
      if (typeof value === "number") return nf.format(value);
      if (typeof value !== "string" || !/^-?\d+(\.\d+)?$/.test(value)) return plain(value);
      return nf.format(value as unknown as number);
    };
  }
  switch (type) {
    case "integer": {
      const nf = new Intl.NumberFormat(locale, { maximumFractionDigits: 0 });
      return (value) => (typeof value === "number" ? nf.format(value) : plain(value));
    }
    case "number": {
      const nf = new Intl.NumberFormat(locale, { maximumFractionDigits: 10 });
      return (value) => (typeof value === "number" ? nf.format(value) : plain(value));
    }
    case "decimal":
      return decimalFormatter(locale);
    case "date": {
      const df = new Intl.DateTimeFormat(locale, { dateStyle: "medium", timeZone: "UTC" });
      return (value) => {
        const m = typeof value === "string" ? ISO_DATE.exec(value) : null;
        if (!m) return plain(value);
        const date = new Date(Date.UTC(Number(m[1]), Number(m[2]) - 1, Number(m[3])));
        date.setUTCFullYear(Number(m[1]));
        return df.format(date);
      };
    }
    case "datetime": {
      const local = new Intl.DateTimeFormat(locale, { dateStyle: "medium", timeStyle: "short" });
      const naive = new Intl.DateTimeFormat(locale, { dateStyle: "medium", timeStyle: "short", timeZone: "UTC" });
      return (value) => {
        if (typeof value !== "string") return plain(value);
        const zoned = ZONED.test(value);
        const date = new Date(zoned ? value : `${value}Z`);
        if (Number.isNaN(date.getTime())) return value;
        return (zoned ? local : naive).format(date);
      };
    }
    case "time": {
      const tf = new Intl.DateTimeFormat(locale, { timeStyle: "short", timeZone: "UTC" });
      return (value) => {
        const m = typeof value === "string" ? ISO_TIME.exec(value) : null;
        if (!m) return plain(value);
        return tf.format(new Date(Date.UTC(1970, 0, 1, Number(m[1]), Number(m[2]), Number(m[3] ?? 0))));
      };
    }
    case "boolean":
      return (value) => (value === true ? "✓" : value === false ? "" : plain(value));
    default:
      return plain;
  }
}

function plain(value: CellValue): string {
  return value === null || value === undefined ? "" : String(value);
}

// A decimal comes as a string, so that no digit is lost; it keeps the
// digits after the point that the server sent ("120.50" stays two).
function decimalFormatter(locale: string | undefined): Formatter {
  const byDigits = new Map<number, Intl.NumberFormat>();
  return (value) => {
    if (typeof value === "number") value = String(value);
    if (typeof value !== "string" || !/^-?\d+(\.\d+)?$/.test(value)) return plain(value);
    const digits = value.includes(".") ? value.length - value.indexOf(".") - 1 : 0;
    let nf = byDigits.get(digits);
    if (!nf) {
      nf = new Intl.NumberFormat(locale, {
        minimumFractionDigits: Math.min(digits, 20),
        maximumFractionDigits: Math.min(digits, 20),
      });
      byDigits.set(digits, nf);
    }
    // A string keeps every digit where the engine formats decimals exactly
    // (Intl.NumberFormat v3); elsewhere it is read as a number.
    return nf.format(value as unknown as number);
  };
}

// Money has the digits of its currency (none for JPY, two for EUR), a
// percentage those of its value (0.125 is 12.5%), and a unit those of its
// value (50 percent is 50%), unless the column has `decimals`. Only the
// text changes: the value stays as it is. Null for a unit the browser
// does not know.
function styledFormatter(
  locale: string | undefined,
  decimals: number | null | undefined,
  style: NumberStyle,
): Formatter | null {
  const base: Intl.NumberFormatOptions =
    style.style === "currency"
      ? { style: "currency", currency: style.currency ?? "", currencyDisplay: style.currencyDisplay ?? "symbol" }
      : style.style === "unit"
        ? { style: "unit", unit: style.unit ?? "", unitDisplay: style.unitDisplay ?? "short" }
        : { style: "percent" };
  try {
    new Intl.NumberFormat(locale, base);
  } catch {
    return null;
  }
  const unit = style.style === "unit";
  const fixed = typeof decimals === "number" ? decimals : null;
  const byDigits = new Map<number | null, Intl.NumberFormat>();
  const numberFormat = (digits: number | null): Intl.NumberFormat => {
    let nf = byDigits.get(digits);
    if (!nf) {
      nf = new Intl.NumberFormat(locale, digits === null ? base : { ...base, minimumFractionDigits: digits, maximumFractionDigits: digits });
      byDigits.set(digits, nf);
    }
    return nf;
  };
  // A number's percentage keeps up to eight digits after the point: the
  // ten of a number column, less the two of the multiplication by 100.
  const percentOfNumber = new Intl.NumberFormat(locale, { style: "percent", maximumFractionDigits: 8 });
  // A number in a unit keeps up to ten, as a number column does.
  const unitOfNumber = unit ? new Intl.NumberFormat(locale, { ...base, maximumFractionDigits: 10 }) : null;
  return (value) => {
    if (typeof value === "number" && Number.isFinite(value)) {
      if (style.style === "percent" && fixed === null) return percentOfNumber.format(value);
      if (unitOfNumber && fixed === null) return unitOfNumber.format(value);
      return numberFormat(fixed).format(value);
    }
    if (typeof value !== "string" || !NUMERIC.test(value)) return plain(value);
    // A decimal's percentage keeps its digits, less two: "0.125" is 12.5%;
    // in a unit, all of them: "12.50" kg is 12.50 kg.
    let digits = fixed;
    if (digits === null && (style.style === "percent" || unit)) {
      const point = value.indexOf(".");
      const shift = unit ? 1 : 3;
      digits = point < 0 ? 0 : Math.min(Math.max(value.length - point - shift, 0), 20);
    }
    // A string keeps every digit where the engine formats decimals exactly.
    return numberFormat(digits).format(value as unknown as number);
  };
}

/** A column of many values: each value as `format` shows it, apart. */
export function manyFormatter(format: Formatter): Formatter {
  return (value) => (Array.isArray(value) ? (value as CellValue[]).map(format).join(", ") : format(value));
}

/** The text of a value for a copy: the value itself (the values of many, apart). */
export function copyText(value: CellValue): string {
  if (Array.isArray(value)) return (value as CellValue[]).map(copyText).join(", ");
  if (value === true) return "TRUE";
  if (value === false) return "FALSE";
  return plain(value);
}

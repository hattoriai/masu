import { expect, test } from "@playwright/test";
import { grid, header, openPage, rowText } from "./support";

// A list, not a sheet, on the Open a row page with `?list=on`: a click and
// the arrows select a row whole (`select={:row}`), no cell edits, and the
// columns neither resize nor move. Its columns: name, city, seats, a link.

const row = (index: number) => `#open .masu-body .masu-row[aria-rowindex="${index + 2}"]`;

test.beforeEach(async ({ page }) => {
  await openPage(page, "/open?list=on");
});

test("a click anywhere on a row opens it, and selects the row whole, with no cell of its own", async ({ page }) => {
  const [name] = await rowText(page, "open", 2);
  await page.locator("#open-r2-c2").click();
  await expect(page.locator("#opened")).toHaveText(`Opened ${name}`);
  await expect(page.locator("#open .masu-editor")).toHaveCount(0);

  await expect(page.locator(row(2))).toHaveClass(/masu-row-active/);
  await expect(page.locator("#open .masu-cell.masu-active")).toHaveCount(0);
  await expect(page.locator(`${row(2)} .masu-cell.masu-selected`)).toHaveCount(4);
  await expect(grid(page, "open")).toHaveAttribute("aria-activedescendant", "open-r2");
  // No column is selected, and a click shows no outline: the keys do.
  await expect(page.locator("#open .masu-hcell.masu-col-selected")).toHaveCount(0);
  await expect(page.locator("#open .masu-body.masu-keys")).toHaveCount(0);
  await page.keyboard.press("ArrowDown");
  await expect(page.locator("#open .masu-body.masu-keys")).toHaveCount(1);
});

test("↑ and ↓ go from row to row, ← and → do not leave it, and Enter opens it", async ({ page }) => {
  await page.locator("#open-r0-c0").click();
  await page.keyboard.press("ArrowDown");
  await page.keyboard.press("ArrowRight");
  await page.keyboard.press("ArrowRight");
  await expect(grid(page, "open")).toHaveAttribute("aria-activedescendant", "open-r1");
  await expect(page.locator(row(1))).toHaveClass(/masu-row-active/);

  const [name] = await rowText(page, "open", 1);
  await page.keyboard.press("Enter");
  await expect(page.locator("#opened")).toHaveText(`Opened ${name}`);
  await expect(page.locator("#open .masu-editor")).toHaveCount(0);

  await page.keyboard.press("End");
  await expect(grid(page, "open")).toHaveAttribute("aria-activedescendant", "open-r199");
  await page.keyboard.press("Home");
  await expect(grid(page, "open")).toHaveAttribute("aria-activedescendant", "open-r0");
});

test("a drag selects no range of cells", async ({ page }) => {
  const from = (await page.locator("#open-r1-c0").boundingBox())!;
  const to = (await page.locator("#open-r4-c1").boundingBox())!;
  await page.mouse.move(from.x + 10, from.y + 10);
  await page.mouse.down();
  await page.mouse.move(to.x + 10, to.y + 10, { steps: 5 });
  await page.mouse.up();
  await expect(page.locator("#open .masu-row-selected")).toHaveCount(1);
});

test("the columns neither resize nor move: no edges to drag, and a drag of a header sorts", async ({ page }) => {
  await expect(page.locator("#open .masu-resizer")).toHaveCount(0);

  const name = (await header(page, "open", "name").boundingBox())!;
  const city = (await header(page, "open", "city").boundingBox())!;
  await page.mouse.move(name.x + 20, name.y + name.height / 2);
  await page.mouse.down();
  await page.mouse.move(city.x + city.width - 5, city.y + city.height / 2, { steps: 6 });
  await page.mouse.up();
  const keys = await page.locator("#open .masu-hcell[data-key]").evaluateAll((cells) => cells.map((cell) => cell.getAttribute("data-key")));
  expect(keys.slice(0, 2)).toEqual(["name", "city"]);
  await expect(page.locator("#open .masu-drop")).toHaveCount(0);

  await grid(page, "open").focus();
  await page.keyboard.press("ArrowUp");
  await page.keyboard.press("Alt+Shift+ArrowRight");
  const after = await page.locator("#open .masu-hcell[data-key]").evaluateAll((cells) => cells.map((cell) => cell.getAttribute("data-key")));
  expect(after.slice(0, 2)).toEqual(["name", "city"]);
});

test.describe("with no row selected (select={:none})", () => {
  test.beforeEach(async ({ page }) => {
    await openPage(page, "/open?list=none");
  });

  test("a click opens the row and leaves nothing marked; the keys show where they are", async ({ page }) => {
    const [name] = await rowText(page, "open", 2);
    await page.locator("#open-r2-c1").click();
    await expect(page.locator("#opened")).toHaveText(`Opened ${name}`);
    await expect(page.locator("#open .masu-cell.masu-selected")).toHaveCount(0);
    await expect(page.locator("#open .masu-cell.masu-active")).toHaveCount(0);
    await expect(page.locator("#open .masu-body.masu-keys")).toHaveCount(0);

    await page.keyboard.press("ArrowDown");
    await expect(grid(page, "open")).toHaveAttribute("aria-activedescendant", "open-r3");
    await expect(page.locator("#open .masu-body.masu-keys")).toHaveCount(1);
    await expect(page.locator(row(3))).toHaveClass(/masu-row-active/);
    await expect(page.locator(row(3))).toHaveAttribute("aria-selected", "false");

    const [next] = await rowText(page, "open", 3);
    await page.keyboard.press("Enter");
    await expect(page.locator("#opened")).toHaveText(`Opened ${next}`);
  });
});

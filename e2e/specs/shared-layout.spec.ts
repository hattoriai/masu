import { expect, test, type Page } from "@playwright/test";
import { header, openPage, rowText } from "./support";

// Two grids with one layout that the LiveView keeps (`on_layout`), on the
// Shared layout page: name, email and city. A change in one shows in the
// other, and the app's own change shows in both.

const cols = (page: Page, id: string) =>
  page.locator(`#${id}-content`).evaluate((el) => (el as HTMLElement).style.getPropertyValue("--masu-cols").split(" "));

const headers = (page: Page, id: string) =>
  page.locator(`#${id} .masu-hcell[data-key]`).evaluateAll((cells) => cells.map((cell) => cell.getAttribute("data-key")));

test.beforeEach(async ({ page }) => {
  await openPage(page, "/shared-layout");
});

test("a column resized in one grid takes that width in the other", async ({ page }) => {
  const resizer = header(page, "first", "name").locator(".masu-resizer");
  const box = (await resizer.boundingBox())!;
  const before = parseInt((await cols(page, "first"))[0], 10);
  await page.mouse.move(box.x + 4, box.y + box.height / 2);
  await page.mouse.down();
  await page.mouse.move(box.x + 84, box.y + box.height / 2, { steps: 4 });
  await page.mouse.up();

  await expect.poll(async () => (await cols(page, "first"))[0]).toBe(`${before + 80}px`);
  await expect.poll(async () => (await cols(page, "second"))[0]).toBe(`${before + 80}px`);
});

test("a column the app hides after the grids open goes from both, and their rows with it", async ({ page }) => {
  const first = await rowText(page, "first", 0);
  expect(first).toHaveLength(3);

  await page.locator("#hide-city").click();

  for (const id of ["first", "second"]) {
    await expect.poll(() => headers(page, id)).toEqual(["name", "email"]);
    await expect.poll(async () => await rowText(page, id, 0)).toEqual(first.slice(0, 2));
  }
  await expect(page.locator(".masu [id$='-c2']")).toHaveCount(0);
});

// Run with Playwright and Chromium available: node art/test.cjs
const { chromium } = require('playwright')
const assert = require('node:assert/strict')
const { pathToFileURL } = require('node:url')

async function test() {
  const browser = await chromium.launch()
  try {
    const page = await browser.newPage()
    await page.goto(pathToFileURL(__dirname + '/index.html').href)
    await page.selectOption('select', 'All')
    const cards = page.locator('article')
    assert.equal(await cards.count(), 85)
    await page.evaluate(() => Promise.all([...document.querySelectorAll('article img')].map(async i => { await i.decode().catch(() => {throw Error(i.src)}) })))
    await page.fill('input', 'forge')
    assert.equal(await cards.count(), 1)
    await cards.first().click()
    await page.getByText('3×', {exact:true}).click()
    assert.equal(await page.locator('dialog img').evaluate(i => i.width), 464*3)
    await page.keyboard.press('Escape')
    await page.fill('input', 'water-grass')
    assert.match(await cards.innerText(), /Blob tiles\/water/)
    await page.fill('input', 'no results please')
    assert.equal(await cards.count(), 0)
    console.log('Gallery checks passed')
  } finally { await browser.close() }
}
test()

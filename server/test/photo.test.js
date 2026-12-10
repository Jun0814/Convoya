const { readFileSync } = require("fs");
const path = require("path");
const test = require("node:test");
const assert = require("node:assert/strict");

const { preparePhoto } = require("../src/storage");

const png = Buffer.from(
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==",
  "base64",
);

test("png is stored as png", async () => {
  const photo = await preparePhoto(png, "application/octet-stream");
  assert.equal(photo.contentType, "image/png");
  assert.equal(photo.ext, "png");
});

test("an iPhone HEIC photo is saved as JPEG", async () => {
  const heic = readFileSync(path.join(__dirname, "fixtures/pixel.heic"));
  const photo = await preparePhoto(heic, "image/heic");
  assert.equal(photo.contentType, "image/jpeg");
  assert.equal(photo.ext, "jpg");
  assert.equal(photo.buffer[0], 0xff);
  assert.equal(photo.buffer[1], 0xd8);
});

test("an iPhone HEIC header is not treated as an unsupported file", async () => {
  const heic = Buffer.alloc(24);
  heic.write("ftyp", 4, "ascii");
  heic.write("mif1", 8, "ascii");
  await assert.rejects(
    () => preparePhoto(heic, "application/octet-stream"),
    (error) => error.message === "Could not read this iPhone photo.",
  );
});

const { randomUUID } = require("crypto");
const convert = require("heic-convert");

const heifBrands = new Set([
  "heic",
  "heix",
  "hevc",
  "hevx",
  "heim",
  "heis",
  "heif",
  "mif1",
  "msf1",
]);

// iPhone library photos are usually HEIC, so those are saved as JPEG.
async function preparePhoto(buffer, contentType) {
  let type = detectImage(buffer, contentType);
  if (!type) {
    throw photoError(400, "Use a JPG, PNG, WebP, or iPhone HEIC photo.");
  }
  if (type === "image/heic") {
    try {
      const jpeg = await convert({ buffer, format: "JPEG", quality: 0.82 });
      buffer = Buffer.from(jpeg);
    } catch {
      throw photoError(400, "Could not read this iPhone photo.");
    }
    type = "image/jpeg";
  }
  const ext = type === "image/png" ? "png" : type === "image/webp" ? "webp" : "jpg";
  return { buffer, contentType: type, ext };
}

function detectImage(buffer, contentType) {
  if (buffer.length >= 3 && buffer[0] === 0xff && buffer[1] === 0xd8) {
    return "image/jpeg";
  }
  if (buffer.length >= 8 && buffer.toString("hex", 0, 8) === "89504e470d0a1a0a") {
    return "image/png";
  }
  if (
    buffer.length >= 12 &&
    buffer.toString("ascii", 0, 4) === "RIFF" &&
    buffer.toString("ascii", 8, 12) === "WEBP"
  ) {
    return "image/webp";
  }
  if (isHeif(buffer)) {
    return "image/heic";
  }
  const type = String(contentType || "").split(";")[0].trim().toLowerCase();
  if (type === "image/jpeg" || type === "image/jpg") {
    return "image/jpeg";
  }
  if (type === "image/png" || type === "image/webp") {
    return type;
  }
  if (type === "image/heic" || type === "image/heif" || type.startsWith("image/heic") || type.startsWith("image/heif")) {
    return "image/heic";
  }
  return "";
}

function isHeif(buffer) {
  if (buffer.length < 12 || buffer.toString("ascii", 4, 8) !== "ftyp") {
    return false;
  }
  const brand = buffer.toString("ascii", 8, 12).toLowerCase();
  return heifBrands.has(brand);
}

// Sends the photo to the public "photos" bucket and returns its URL.
async function uploadPhoto(buffer, contentType, userId) {
  const photo = await preparePhoto(buffer, contentType);
  const base = String(process.env.SUPABASE_URL || "").replace(/\/$/, "");
  const key = process.env.SUPABASE_SECRET_KEY;
  if (!base || !key) {
    throw photoError(500, "Supabase Storage is not configured.");
  }

  const objectPath = `${userId}/${randomUUID()}.${photo.ext}`;
  const response = await fetch(`${base}/storage/v1/object/photos/${objectPath}`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${key}`,
      apikey: key,
      "Content-Type": photo.contentType,
      "x-upsert": "true",
    },
    body: photo.buffer,
  });

  if (!response.ok) {
    const text = await response.text();
    const missing = response.status === 404 || text.includes("Bucket not found");
    throw photoError(
      502,
      missing
        ? "Create a public bucket named photos in Supabase Storage."
        : "Could not upload the photo.",
    );
  }

  return `${base}/storage/v1/object/public/photos/${objectPath}`;
}

function photoError(status, message) {
  const error = new Error(message);
  error.status = status;
  return error;
}

module.exports = { uploadPhoto, preparePhoto };

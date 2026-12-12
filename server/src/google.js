// Gemini suggests stops. Places turns a name into a real spot.
// Routes draws the drive.

async function searchPlaces(text) {
  const query = String(text || "").trim();
  if (!query) {
    return [];
  }
  const key = process.env.GOOGLE_PLACES_API_KEY;
  if (!key) {
    throw googleError(500, "Place search is not configured.");
  }
  const response = await fetch("https://places.googleapis.com/v1/places:searchText", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "X-Goog-Api-Key": key,
      "X-Goog-FieldMask": "places.displayName,places.formattedAddress,places.location",
    },
    body: JSON.stringify({
      textQuery: query,
      regionCode: "MY",
      maxResultCount: 8,
    }),
  });
  const data = await readJson(response);
  if (!response.ok) {
    throw googleError(502, "Could not search places.");
  }
  return (data.places || [])
    .map((place) => ({
      name: place.displayName?.text || "Place",
      address: place.formattedAddress || "",
      x: place.location?.latitude,
      y: place.location?.longitude,
    }))
    .filter((place) => Number.isFinite(place.x) && Number.isFinite(place.y));
}

async function buildRoute(stops) {
  const points = (Array.isArray(stops) ? stops : [])
    .map((stop) => ({ x: Number(stop.x), y: Number(stop.y) }))
    .filter((stop) => Number.isFinite(stop.x) && Number.isFinite(stop.y));
  if (points.length < 2) {
    return { points, distanceKm: 0, minutes: 0, step: "" };
  }
  const key = process.env.GOOGLE_ROUTES_API_KEY;
  if (!key) {
    throw googleError(500, "Routes are not configured.");
  }
  const response = await fetch("https://routes.googleapis.com/directions/v2:computeRoutes", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "X-Goog-Api-Key": key,
      "X-Goog-FieldMask":
        "routes.polyline.encodedPolyline,routes.distanceMeters,routes.duration,routes.legs.steps.distanceMeters,routes.legs.steps.navigationInstruction,routes.legs.steps.endLocation",
    },
    body: JSON.stringify({
      origin: location(points[0]),
      destination: location(points[points.length - 1]),
      intermediates: points.slice(1, -1).map(location),
      travelMode: "DRIVE",
      languageCode: "en",
      units: "METRIC",
    }),
  });
  const data = await readJson(response);
  const route = data.routes && data.routes[0];
  if (!response.ok || !route) {
    throw googleError(502, "Could not calculate the route.");
  }
  const meters = Number(route.distanceMeters) || 0;
  const seconds = Number(String(route.duration || "0").replace("s", "")) || 0;
  const steps = [];
  for (const leg of route.legs || []) {
    for (const step of leg.steps || []) {
      const instruction = step.navigationInstruction?.instructions || "";
      if (!instruction) {
        continue;
      }
      const end = step.endLocation?.latLng || {};
      steps.push({
        instruction,
        maneuver: step.navigationInstruction?.maneuver || "",
        meters: Number(step.distanceMeters) || 0,
        x: end.latitude,
        y: end.longitude,
      });
    }
  }
  return {
    points: decodePolyline(route.polyline?.encodedPolyline || ""),
    distanceKm: Math.round(meters / 1000),
    minutes: Math.max(1, Math.round(seconds / 60)),
    step: steps[0]?.instruction || "",
    steps,
  };
}

async function askJune(message, placeNames) {
  const key = process.env.GEMINI_API_KEY;
  if (!key) {
    throw googleError(500, "June is not configured.");
  }
  const names = (Array.isArray(placeNames) ? placeNames : [])
    .map((name) => String(name || "").trim())
    .filter(Boolean);
  const prompt = [
    "You are June, a short helper in a Malaysian group-drive app, called Convoya.",
    "Reply with JSON only, no markdown.",
    '{"reply":"one or two sentences","places":["a real place name"]}',
    "Leave places empty unless the driver wants a stop, cafe, or recommendation.",
    "Suggest at most 3 real places in Malaysia, specific enough to search.",
    names.length ? `The drive visits: ${names.join(" -> ")}.` : "There is no drive yet.",
    `Driver: ${String(message || "").trim()}`,
  ].join("\n");

  const response = await fetch(
    "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent",
    {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-goog-api-key": key,
      },
      body: JSON.stringify({
        contents: [{ parts: [{ text: prompt }] }],
      }),
    },
  );
  const data = await readJson(response);
  if (!response.ok) {
    throw googleError(502, "June could not answer just now.");
  }
  const text = data.candidates?.[0]?.content?.parts?.map((part) => part.text || "").join("") || "";
  const parsed = readJune(text);
  const places = [];
  for (const name of parsed.places) {
    const found = await searchPlaces(`${name} Malaysia`);
    if (found[0] && !places.some((place) => place.name === found[0].name)) {
      places.push(found[0]);
    }
  }
  return { reply: parsed.reply, places };
}

function location(point) {
  return { location: { latLng: { latitude: point.x, longitude: point.y } } };
}

function readJune(text) {
  const cleaned = String(text || "").replace(/```json/gi, "").replace(/```/g, "").trim();
  const start = cleaned.indexOf("{");
  const end = cleaned.lastIndexOf("}");
  if (start >= 0 && end > start) {
    try {
      const json = JSON.parse(cleaned.slice(start, end + 1));
      const places = Array.isArray(json.places)
        ? json.places
            .map((item) => (typeof item === "string" ? item : item && item.name))
            .filter(Boolean)
            .slice(0, 3)
        : [];
      return { reply: String(json.reply || "Here are a few places."), places };
    } catch {
      // The model sometimes adds a sentence around the JSON.
    }
  }
  return { reply: cleaned || "I could not think of a stop.", places: [] };
}

function decodePolyline(encoded) {
  const points = [];
  let index = 0;
  let lat = 0;
  let lng = 0;
  while (index < encoded.length) {
    let shift = 0;
    let result = 0;
    let byte;
    do {
      byte = encoded.charCodeAt(index++) - 63;
      result |= (byte & 0x1f) << shift;
      shift += 5;
    } while (byte >= 0x20);
    lat += result & 1 ? ~(result >> 1) : result >> 1;
    shift = 0;
    result = 0;
    do {
      byte = encoded.charCodeAt(index++) - 63;
      result |= (byte & 0x1f) << shift;
      shift += 5;
    } while (byte >= 0x20);
    lng += result & 1 ? ~(result >> 1) : result >> 1;
    points.push({ x: lat / 1e5, y: lng / 1e5 });
  }
  return points;
}

async function readJson(response) {
  const text = await response.text();
  if (!text) {
    return {};
  }
  try {
    return JSON.parse(text);
  } catch {
    return {};
  }
}

function googleError(status, message) {
  const error = new Error(message);
  error.status = status;
  return error;
}

module.exports = { searchPlaces, buildRoute, askJune };

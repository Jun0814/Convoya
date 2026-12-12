const crypto = require("crypto");
const { RtcRole, RtcTokenBuilder } = require("agora-token");

function voiceUid(userId) {
  const value = crypto.createHash("sha256").update(String(userId)).digest().readUInt32BE(0);
  return value === 0 ? 1 : value;
}

function voiceToken(channel, userId) {
  const appId = process.env.AGORA_APP_ID;
  const certificate = process.env.AGORA_APP_CERTIFICATE;
  if (!appId || !certificate) {
    const error = new Error("Voice is not configured.");
    error.status = 500;
    throw error;
  }
  const uid = voiceUid(userId);
  const expire = Math.floor(Date.now() / 1000) + 6 * 60 * 60;
  return {
    appId,
    channel,
    uid,
    token: RtcTokenBuilder.buildTokenWithUid(
      appId,
      certificate,
      channel,
      uid,
      RtcRole.PUBLISHER,
      expire,
      expire,
    ),
  };
}

module.exports = { voiceToken, voiceUid };

require("dotenv").config();

const http = require("http");
const { Server } = require("socket.io");

const { connect } = require("./db");
const { createApp, saveLocation, listLocations, readToken } = require("./app");

const app = createApp();
const server = http.createServer(app);
const io = new Server(server, { cors: { origin: "*" } });

io.use((socket, next) => {
  const userId = readToken(`Bearer ${socket.handshake.auth.token || ""}`);
  if (!userId) {
    return next(new Error("Sign in again."));
  }
  socket.userId = userId;
  next();
});

io.on("connection", (socket) => {
  socket.on("join-event", async (eventId) => {
    socket.join(eventId);
    socket.emit("locations", await listLocations(eventId));
  });

  socket.on("location", async (body) => {
    try {
      const drivers = await saveLocation(socket.userId, body || {});
      if (drivers) {
        io.to(body.eventId).emit("locations", drivers);
      }
    } catch (error) {
      console.error(error);
    }
  });
});

connect();
const port = Number(process.env.PORT) || 5001;
server.listen(port, () => {
  console.log(`Convoya API on http://localhost:${port}`);
});

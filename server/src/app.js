const express = require("express");
const cors = require("cors");
const multer = require("multer");

const { query } = require("./db");
const { uploadPhoto } = require("./storage");
const { searchPlaces, buildRoute, askJune } = require("./google");
const { voiceToken } = require("./voice");
const {
  hashPassword,
  checkPassword,
  signToken,
  readToken,
  publicUser,
} = require("./auth");

const photoUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 5 * 1024 * 1024 },
});

function createApp() {
  const app = express();
  app.use(cors());
  app.use(express.json());

  app.get("/health", (_req, res) => {
    res.json({ ok: true });
  });

  app.post("/api/photos", auth, (req, res, next) => {
    photoUpload.single("photo")(req, res, (error) => {
      if (error) {
        return fail(res, 400, "Use a photo under 5 MB.");
      }
      next();
    });
  }, async (req, res, next) => {
    try {
      if (!req.file) {
        return fail(res, 400, "Choose a photo.");
      }
      const url = await uploadPhoto(req.file.buffer, req.file.mimetype, req.userId);
      res.status(201).json({ url });
    } catch (error) {
      next(error);
    }
  });

  app.get("/api/places", auth, async (req, res, next) => {
    try {
      const text = String(req.query.q || "").trim();
      if (!text) {
        return fail(res, 400, "Type a place to search.");
      }
      res.json({ places: await searchPlaces(text) });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/routes", auth, async (req, res, next) => {
    try {
      res.json(await buildRoute(req.body.places));
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/june", auth, async (req, res, next) => {
    try {
      const message = String(req.body.message || "").trim();
      if (!message) {
        return fail(res, 400, "Ask June something.");
      }
      res.json(await askJune(message, req.body.places));
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/register", async (req, res, next) => {
    try {
      const name = String(req.body.name || "").trim();
      const email = String(req.body.email || "").trim().toLowerCase();
      const username = cleanHandle(req.body.username);
      const password = String(req.body.password || "");
      if (!name || !email.includes("@") || !/^[a-z0-9_]{3,20}$/.test(username)) {
        return fail(res, 400, "Check your name, email, and username.");
      }
      if (password.length < 6) {
        return fail(res, 400, "Use at least 6 characters.");
      }
      const row = await query(
        `insert into "User" ("name", "email", "username", "passwordHash")
         values ($1, $2, $3, $4)
         returning *`,
        [name, email, username, await hashPassword(password)],
      );
      sendAuth(res, row.rows[0]);
    } catch (error) {
      if (error.code === "23505") {
        return fail(res, 409, "That email or username is already in use.");
      }
      next(error);
    }
  });

  app.post("/api/login", async (req, res, next) => {
    try {
      const email = String(req.body.email || "").trim().toLowerCase();
      const password = String(req.body.password || "");
      const found = await query(`select * from "User" where "email" = $1`, [email]);
      const user = found.rows[0];
      if (!user || !(await checkPassword(password, user.passwordHash))) {
        return fail(res, 401, "Email or password is incorrect.");
      }
      sendAuth(res, user);
    } catch (error) {
      next(error);
    }
  });

  app.get("/api/me", auth, async (req, res, next) => {
    try {
      res.json({ user: publicUser(await mustUser(req.userId)) });
    } catch (error) {
      next(error);
    }
  });

  app.patch("/api/me", auth, async (req, res, next) => {
    try {
      const name = String(req.body.name || "").trim();
      if (!name) {
        return fail(res, 400, "Enter your name.");
      }
      const photo = req.body.photoUrl == null ? null : String(req.body.photoUrl);
      const row = await query(
        `update "User"
         set "name" = $2,
             "photoUrl" = coalesce($3, "photoUrl"),
             "updatedAt" = now()
         where "userId" = $1
         returning *`,
        [req.userId, name, photo],
      );
      res.json({ user: publicUser(row.rows[0]) });
    } catch (error) {
      next(error);
    }
  });

  app.get("/api/cars", auth, async (req, res, next) => {
    try {
      const rows = await query(
        `select * from "Car" where "userId" = $1 order by "brand", "model"`,
        [req.userId],
      );
      res.json({ cars: rows.rows.map(carJson) });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/cars", auth, async (req, res, next) => {
    try {
      const car = readCar(req.body);
      if (!car) {
        return fail(res, 400, "Check the car details.");
      }
      const row = await query(
        `insert into "Car"
         ("userId", "brand", "model", "variant", "year", "engineCc", "horsepower", "torqueNm", "photoUrl")
         values ($1,$2,$3,$4,$5,$6,$7,$8,$9)
         returning *`,
        [req.userId, car.brand, car.model, car.variant, car.year, car.engineCc, car.horsepower, car.torqueNm, car.photoUrl],
      );
      res.status(201).json({ car: carJson(row.rows[0]) });
    } catch (error) {
      if (error.code === "23505") {
        return fail(res, 409, "You already added this car.");
      }
      next(error);
    }
  });

  app.delete("/api/cars/:id", auth, async (req, res, next) => {
    try {
      const owned = await query(
        `delete from "Car" where "carId" = $1 and "userId" = $2 returning "carId"`,
        [req.params.id, req.userId],
      );
      if (owned.rowCount === 0) {
        return fail(res, 404, "Car not found.");
      }
      res.json({ ok: true });
    } catch (error) {
      if (error.code === "23503") {
        return fail(res, 409, "This car is still used on an event.");
      }
      next(error);
    }
  });

  app.get("/api/people", auth, async (req, res, next) => {
    try {
      const text = String(req.query.q || "").trim().toLowerCase().replace(/^@/, "");
      if (!text) {
        return res.json({ people: [] });
      }
      const like = `%${text}%`;
      const rows = await query(
        `select * from "User"
         where "userId" <> $1
           and ("username" like $2 or lower("name") like $2 or "email" like $2)
         order by "username"
         limit 20`,
        [req.userId, like],
      );
      const friendIds = await friendIdSet(req.userId);
      const requests = await requestSets(req.userId);
      res.json({
        people: rows.rows.map((row) => ({
          ...publicUser(row),
          isFriend: friendIds.has(row.userId),
          request: requests.sent.has(row.userId)
            ? "sent"
            : requests.received.has(row.userId)
              ? "received"
              : null,
        })),
      });
    } catch (error) {
      next(error);
    }
  });

  app.get("/api/friends", auth, async (req, res, next) => {
    try {
      const rows = await query(
        `select u.* from "Friendship" f
         join "User" u on u."userId" = f."friendId"
         where f."userId" = $1
         order by u."name"`,
        [req.userId],
      );
      res.json({ friends: rows.rows.map(publicUser) });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/friends", auth, async (req, res, next) => {
    try {
      const username = cleanHandle(req.body.username);
      const found = await query(`select * from "User" where "username" = $1`, [username]);
      const friend = found.rows[0];
      if (!friend || friend.userId === req.userId) {
        return fail(res, 404, "No one uses that username.");
      }
      const already = await query(
        `select 1 from "Friendship" where "userId" = $1 and "friendId" = $2`,
        [req.userId, friend.userId],
      );
      if (already.rowCount > 0) {
        return fail(res, 409, "You are already friends.");
      }
      const incoming = await query(
        `select * from "FriendRequest"
         where "fromUserId" = $1 and "toUserId" = $2 and "status" = 'pending'`,
        [friend.userId, req.userId],
      );
      if (incoming.rowCount > 0) {
        await acceptFriendRequest(incoming.rows[0]);
        return res.status(201).json({ friend: publicUser(friend), status: "accepted" });
      }
      const previous = await query(
        `select * from "FriendRequest" where "fromUserId" = $1 and "toUserId" = $2`,
        [req.userId, friend.userId],
      );
      if (previous.rowCount > 0 && previous.rows[0].status === "pending") {
        return res.status(201).json({ friend: publicUser(friend), status: "pending" });
      }
      let requestId;
      if (previous.rowCount > 0) {
        requestId = previous.rows[0].friendRequestId;
        await query(
          `update "FriendRequest" set "status" = 'pending' where "friendRequestId" = $1`,
          [requestId],
        );
      } else {
        const created = await query(
          `insert into "FriendRequest" ("fromUserId", "toUserId", "status")
           values ($1, $2, 'pending')
           returning "friendRequestId"`,
          [req.userId, friend.userId],
        );
        requestId = created.rows[0].friendRequestId;
      }
      const me = await mustUser(req.userId);
      await query(
        `insert into "Notification" ("userId", "title", "message", "friendRequestId")
         values ($1, 'Friend request', $2, $3)`,
        [friend.userId, `${me.name} wants to add you as a friend.`, requestId],
      );
      res.status(201).json({ friend: publicUser(friend), status: "pending" });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/friends/:id/accept", auth, async (req, res, next) => {
    try {
      const found = await query(
        `select * from "FriendRequest"
         where "friendRequestId" = $1 and "toUserId" = $2 and "status" = 'pending'`,
        [req.params.id, req.userId],
      );
      const row = found.rows[0];
      if (!row) {
        return fail(res, 404, "Friend request not found.");
      }
      await acceptFriendRequest(row);
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/friends/:id/decline", auth, async (req, res, next) => {
    try {
      const updated = await query(
        `update "FriendRequest" set "status" = 'declined'
         where "friendRequestId" = $1 and "toUserId" = $2 and "status" = 'pending'
         returning "friendRequestId"`,
        [req.params.id, req.userId],
      );
      if (updated.rowCount === 0) {
        return fail(res, 404, "Friend request not found.");
      }
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.delete("/api/friends/:id", auth, async (req, res, next) => {
    try {
      await query(
        `delete from "Friendship"
         where ("userId" = $1 and "friendId" = $2)
            or ("userId" = $2 and "friendId" = $1)`,
        [req.userId, req.params.id],
      );
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.get("/api/clubs", auth, async (req, res, next) => {
    try {
      const rows = await query(
        `select c."clubId", c."ownerId", c."handle", c."name", c."description",
           c."isPublic", c."coverUrl", u."name" as "ownerName"
         from "Club" c
         join "User" u on u."userId" = c."ownerId"
         order by c."createdAt" desc`,
      );
      const clubs = [];
      for (const row of rows.rows) {
        const count = await query(
          `select count(*) as total from "ClubMember" where "clubId" = $1`,
          [row.clubId],
        );
        const mine = await query(
          `select 1 from "ClubMember" where "clubId" = $1 and "userId" = $2`,
          [row.clubId, req.userId],
        );
        row.memberCount = Number(count.rows[0].total);
        row.isMember = mine.rowCount > 0;
        clubs.push(await clubJson(row));
      }
      res.json({ clubs });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/clubs", auth, async (req, res, next) => {
    try {
      const handle = cleanHandle(req.body.handle);
      const name = String(req.body.name || "").trim();
      const description = String(req.body.description || "").trim();
      const isPublic = Boolean(req.body.isPublic);
      if (!name || !/^[a-z0-9_]{3,20}$/.test(handle)) {
        return fail(res, 400, "Check the club name and handle.");
      }
      const created = await query(
        `insert into "Club" ("ownerId", "handle", "name", "description", "isPublic", "coverUrl")
         values ($1,$2,$3,$4,$5,$6) returning *`,
        [req.userId, handle, name, description, isPublic, String(req.body.coverUrl || "")],
      );
      const club = created.rows[0];
      await query(
        `insert into "ClubMember" ("clubId", "userId", "role") values ($1, $2, 'owner')`,
        [club.clubId, req.userId],
      );
      const usernames = Array.isArray(req.body.invites) ? req.body.invites : [];
      for (const raw of usernames) {
        await inviteUsername(req.userId, club, raw);
      }
      const full = await query(
        `select c."clubId", c."ownerId", c."handle", c."name", c."description",
           c."isPublic", c."coverUrl", u."name" as "ownerName",
           1 as "memberCount", true as "isMember"
         from "Club" c join "User" u on u."userId" = c."ownerId"
         where c."clubId" = $1`,
        [club.clubId],
      );
      res.status(201).json({ club: await clubJson(full.rows[0]) });
    } catch (error) {
      if (error.code === "23505") {
        return fail(res, 409, "That handle is already used.");
      }
      next(error);
    }
  });

  app.post("/api/clubs/:id/join", auth, async (req, res, next) => {
    try {
      const club = await oneClub(req.params.id);
      if (!club) {
        return fail(res, 404, "Club not found.");
      }
      if (await isMember(club.clubId, req.userId)) {
        return res.json({ ok: true });
      }
      if (!club.isPublic) {
        const invite = await query(
          `select 1 from "ClubInvite"
           where "clubId" = $1 and "toUserId" = $2 and "status" = 'accepted'`,
          [club.clubId, req.userId],
        );
        if (invite.rowCount === 0) {
          return fail(res, 403, "This club needs an invite.");
        }
      }
      await query(
        `insert into "ClubMember" ("clubId", "userId", "role") values ($1, $2, 'member')`,
        [club.clubId, req.userId],
      );
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/clubs/:id/leave", auth, async (req, res, next) => {
    try {
      const club = await oneClub(req.params.id);
      if (!club) {
        return fail(res, 404, "Club not found.");
      }
      if (club.ownerId === req.userId) {
        return fail(res, 400, "The owner cannot leave. Delete the club instead.");
      }
      await query(
        `delete from "ClubMember" where "clubId" = $1 and "userId" = $2`,
        [club.clubId, req.userId],
      );
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.delete("/api/clubs/:id/members", auth, async (req, res, next) => {
    try {
      const club = await oneClub(req.params.id);
      if (!club || club.ownerId !== req.userId) {
        return fail(res, 403, "Only the owner can remove a member.");
      }
      const name = String(req.body.name || "").trim();
      const member = await query(
        `select m."userId" from "ClubMember" m
         join "User" u on u."userId" = m."userId"
         where m."clubId" = $1 and u."name" = $2 and m."role" <> 'owner'`,
        [club.clubId, name],
      );
      if (member.rowCount === 0) {
        return fail(res, 404, "Member not found.");
      }
      await query(
        `delete from "ClubMember" where "clubId" = $1 and "userId" = $2`,
        [club.clubId, member.rows[0].userId],
      );
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.delete("/api/clubs/:id", auth, async (req, res, next) => {
    try {
      const removed = await query(
        `delete from "Club" where "clubId" = $1 and "ownerId" = $2 returning "clubId"`,
        [req.params.id, req.userId],
      );
      if (removed.rowCount === 0) {
        return fail(res, 403, "Only the owner can delete this club.");
      }
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/clubs/:id/invites", auth, async (req, res, next) => {
    try {
      const club = await oneClub(req.params.id);
      if (!club || club.ownerId !== req.userId) {
        return fail(res, 403, "Only the owner can invite people.");
      }
      const usernames = Array.isArray(req.body.invites) ? req.body.invites : [];
      for (const raw of usernames) {
        await inviteUsername(req.userId, club, raw);
      }
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.get("/api/invites", auth, async (req, res, next) => {
    try {
      const rows = await query(
        `select i."clubInviteId", i."status", c."clubId", c."name" as "clubName",
           c."handle", sender."name" as "fromName", receiver."username" as "toUsername"
         from "ClubInvite" i
         join "Club" c on c."clubId" = i."clubId"
         join "User" sender on sender."userId" = i."fromUserId"
         join "User" receiver on receiver."userId" = i."toUserId"
         where i."fromUserId" = $1 or i."toUserId" = $1
         order by i."createdAt" desc`,
        [req.userId],
      );
      res.json({
        invites: rows.rows.map((row) => ({
          id: row.clubInviteId,
          clubId: row.clubId,
          clubName: row.clubName,
          handle: row.handle,
          fromName: row.fromName,
          toUsername: row.toUsername,
          status: row.status,
        })),
      });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/invites/:id/accept", auth, async (req, res, next) => {
    try {
      const invite = await query(
        `select * from "ClubInvite" where "clubInviteId" = $1 and "toUserId" = $2`,
        [req.params.id, req.userId],
      );
      const row = invite.rows[0];
      if (!row || row.status !== "pending") {
        return fail(res, 404, "Invite not found.");
      }
      await query(
        `update "ClubInvite" set "status" = 'accepted' where "clubInviteId" = $1`,
        [row.clubInviteId],
      );
      await query(
        `insert into "ClubMember" ("clubId", "userId", "role")
         values ($1, $2, 'member')
         on conflict ("clubId", "userId") do nothing`,
        [row.clubId, req.userId],
      );
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/invites/:id/decline", auth, async (req, res, next) => {
    try {
      const updated = await query(
        `update "ClubInvite" set "status" = 'declined'
         where "clubInviteId" = $1 and "toUserId" = $2 and "status" = 'pending'
         returning "clubInviteId"`,
        [req.params.id, req.userId],
      );
      if (updated.rowCount === 0) {
        return fail(res, 404, "Invite not found.");
      }
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.get("/api/events", auth, async (req, res, next) => {
    try {
      const rows = await query(
        `select e."eventId", e."hostId", e."kind", e."name", e."description",
           e."startsAt", e."endsAt", e."isPublic", e."capacity", e."distanceKm",
           e."started", u."name" as "hostName"
         from "Event" e
         join "User" u on u."userId" = e."hostId"
         order by e."startsAt"`,
      );
      const events = [];
      for (const row of rows.rows) {
        const going = await isGoing(row.eventId, req.userId);
        const invited = await query(
          `select 1 from "EventInvite" where "eventId" = $1 and "toUserId" = $2`,
          [row.eventId, req.userId],
        );
        if (row.isPublic || row.hostId === req.userId || going || invited.rowCount > 0) {
          events.push(await eventJson(row, req.userId));
        }
      }
      res.json({ events });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/events", auth, async (req, res, next) => {
    try {
      const body = req.body || {};
      const kind = body.kind === "car_meet" ? "car_meet" : body.kind === "drive" ? "drive" : "";
      const name = String(body.name || "").trim();
      const places = Array.isArray(body.places) ? body.places : [];
      const car = await query(
        `select * from "Car" where "carId" = $1 and "userId" = $2`,
        [body.carId, req.userId],
      );
      if (!kind || !name || !body.startsAt || car.rowCount === 0) {
        return fail(res, 400, "Check the event, the time, and your car.");
      }
      if (kind === "car_meet" && places.length !== 1) {
        return fail(res, 400, "A car meet needs one place.");
      }
      if (kind === "drive" && places.length < 2) {
        return fail(res, 400, "A drive needs a start and an end.");
      }
      const capacity = body.capacity == null ? null : Number(body.capacity);
      if (capacity != null && capacity < 2) {
        return fail(res, 400, "Capacity must be at least 2.");
      }
      const created = await query(
        `insert into "Event"
         ("hostId", "kind", "name", "description", "startsAt", "endsAt", "isPublic", "capacity", "distanceKm")
         values ($1,$2,$3,$4,$5,$6,$7,$8,$9)
         returning *`,
        [
          req.userId,
          kind,
          name,
          String(body.description || ""),
          body.startsAt,
          body.endsAt || null,
          Boolean(body.isPublic),
          capacity,
          Number(body.distanceKm) || 0,
        ],
      );
      const event = created.rows[0];
      for (let i = 0; i < places.length; i++) {
        const place = places[i];
        await query(
          `insert into "EventStop" ("eventId", "position", "name", "address", "latitude", "longitude")
           values ($1,$2,$3,$4,$5,$6)`,
          [event.eventId, i + 1, String(place.name || "Stop"), String(place.address || ""), Number(place.x) || 0, Number(place.y) || 0],
        );
      }
      const chosen = car.rows[0];
      const label = `${chosen.brand} ${chosen.model} ${chosen.variant}`;
      await query(
        `insert into "EventParticipant" ("eventId", "userId", "carId", "carLabel")
         values ($1,$2,$3,$4)`,
        [event.eventId, req.userId, chosen.carId, label],
      );
      const invites = Array.isArray(body.invites) ? body.invites : [];
      for (const raw of invites) {
        await inviteToEvent(req.userId, event, raw);
      }
      const host = await mustUser(req.userId);
      res.status(201).json({
        event: await eventJson({ ...event, hostName: host.name }, req.userId),
      });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/events/:id/join", auth, async (req, res, next) => {
    try {
      const event = await oneEvent(req.params.id);
      if (!event) {
        return fail(res, 404, "Event not found.");
      }
      if (await isGoing(event.eventId, req.userId)) {
        return res.json({ ok: true });
      }
      if (!event.isPublic && event.hostId !== req.userId) {
        const invited = await query(
          `select 1 from "EventInvite" where "eventId" = $1 and "toUserId" = $2`,
          [event.eventId, req.userId],
        );
        if (invited.rowCount === 0) {
          return fail(res, 403, "This event needs an invite.");
        }
      }
      const car = await query(
        `select * from "Car" where "carId" = $1 and "userId" = $2`,
        [req.body.carId, req.userId],
      );
      if (car.rowCount === 0) {
        return fail(res, 400, "Choose a car from your garage.");
      }
      if (event.capacity != null) {
        const count = await query(
          `select count(*) as total from "EventParticipant" where "eventId" = $1`,
          [event.eventId],
        );
        if (count.rows[0].total >= event.capacity) {
          return fail(res, 409, "This event is full.");
        }
      }
      const chosen = car.rows[0];
      await query(
        `insert into "EventParticipant" ("eventId", "userId", "carId", "carLabel")
         values ($1,$2,$3,$4)`,
        [event.eventId, req.userId, chosen.carId, `${chosen.brand} ${chosen.model} ${chosen.variant}`],
      );
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/events/:id/leave", auth, async (req, res, next) => {
    try {
      const event = await oneEvent(req.params.id);
      if (!event) {
        return fail(res, 404, "Event not found.");
      }
      if (event.hostId === req.userId) {
        return fail(res, 400, "The host cannot leave.");
      }
      await query(
        `delete from "EventParticipant" where "eventId" = $1 and "userId" = $2`,
        [event.eventId, req.userId],
      );
      await query(
        `delete from "DriverLocation" where "eventId" = $1 and "userId" = $2`,
        [event.eventId, req.userId],
      );
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.get("/api/events/:id/locations", auth, async (req, res, next) => {
    try {
      const event = await oneEvent(req.params.id);
      if (!event || !event.started) {
        return fail(res, 403, "Start the drive before sharing location.");
      }
      if (!(await isGoing(event.eventId, req.userId))) {
        return fail(res, 403, "Join this drive to share location.");
      }
      res.json({ drivers: await listLocations(event.eventId) });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/events/:id/location", auth, async (req, res, next) => {
    try {
      const drivers = await saveLocation(req.userId, {
        ...req.body,
        eventId: req.params.id,
      });
      if (!drivers) {
        return fail(res, 403, "Start the drive before sharing location.");
      }
      res.json({ drivers });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/events/:id/voice", auth, async (req, res, next) => {
    try {
      const event = await oneEvent(req.params.id);
      if (!event || !event.started) {
        return fail(res, 403, "Start the drive before using the radio.");
      }
      if (!(await isGoing(event.eventId, req.userId))) {
        return fail(res, 403, "Join this drive to use the radio.");
      }
      res.json(voiceToken(event.eventId, req.userId));
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/events/:id/start", auth, async (req, res, next) => {
    try {
      const updated = await query(
        `update "Event" set "started" = true
         where "eventId" = $1 and "hostId" = $2
         returning "eventId"`,
        [req.params.id, req.userId],
      );
      if (updated.rowCount === 0) {
        return fail(res, 403, "Only the host can start this event.");
      }
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/events/:id/stop", auth, async (req, res, next) => {
    try {
      const updated = await query(
        `update "Event" set "started" = false
         where "eventId" = $1 and "hostId" = $2
         returning "eventId"`,
        [req.params.id, req.userId],
      );
      if (updated.rowCount === 0) {
        return fail(res, 403, "Only the host can stop this event.");
      }
      await query(`delete from "DriverLocation" where "eventId" = $1`, [req.params.id]);
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.delete("/api/events/:id/participants/:userId", auth, async (req, res, next) => {
    try {
      const event = await oneEvent(req.params.id);
      if (!event || event.hostId !== req.userId) {
        return fail(res, 403, "Only the host can remove a driver.");
      }
      if (req.params.userId === event.hostId) {
        return fail(res, 400, "The host stays on the event.");
      }
      await query(
        `delete from "EventParticipant" where "eventId" = $1 and "userId" = $2`,
        [event.eventId, req.params.userId],
      );
      await query(
        `delete from "DriverLocation" where "eventId" = $1 and "userId" = $2`,
        [event.eventId, req.params.userId],
      );
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.delete("/api/events/:id", auth, async (req, res, next) => {
    try {
      const removed = await query(
        `delete from "Event" where "eventId" = $1 and "hostId" = $2 returning "eventId"`,
        [req.params.id, req.userId],
      );
      if (removed.rowCount === 0) {
        return fail(res, 403, "Only the host can delete this event.");
      }
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/events/:id/stops", auth, async (req, res, next) => {
    try {
      const event = await oneEvent(req.params.id);
      if (!event || event.kind !== "drive") {
        return fail(res, 400, "Stops can be added on a drive.");
      }
      const going = await isGoing(event.eventId, req.userId);
      if (!going) {
        return fail(res, 403, "Join the drive before adding a stop.");
      }
      const name = String(req.body.name || "").trim();
      if (!name) {
        return fail(res, 400, "The stop needs a name.");
      }
      const stops = await query(
        `select "position", "name" from "EventStop" where "eventId" = $1 order by "position"`,
        [event.eventId],
      );
      if (stops.rows.some((stop) => stop.name === name) || stops.rows.length < 2) {
        return fail(res, 409, "That place is already on the route.");
      }
      const destination = stops.rows[stops.rows.length - 1].position;
      await query(
        `update "EventStop" set "position" = "position" + 1
         where "eventId" = $1 and "position" = $2`,
        [event.eventId, destination],
      );
      await query(
        `insert into "EventStop" ("eventId", "position", "name", "address", "latitude", "longitude")
         values ($1,$2,$3,$4,$5,$6)`,
        [event.eventId, destination, name, String(req.body.address || ""), Number(req.body.x) || 0, Number(req.body.y) || 0],
      );
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.get("/api/notifications", auth, async (req, res, next) => {
    try {
      const rows = await query(
        `select n.*, r."status" as "friendStatus"
         from "Notification" n
         left join "FriendRequest" r on r."friendRequestId" = n."friendRequestId"
         where n."userId" = $1
         order by n."createdAt" desc`,
        [req.userId],
      );
      res.json({ notifications: rows.rows.map(noteJson) });
    } catch (error) {
      next(error);
    }
  });

  app.post("/api/notifications/:id/read", auth, async (req, res, next) => {
    try {
      await query(
        `update "Notification" set "isRead" = true
         where "notificationId" = $1 and "userId" = $2`,
        [req.params.id, req.userId],
      );
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.use((error, _req, res, _next) => {
    const status = Number(error.status) || 500;
    if (status >= 500) {
      console.error(error);
    }
    res.status(status).json({
      message: status >= 500 && !error.status ? "Something went wrong." : error.message,
    });
  });

  return app;
}

function auth(req, res, next) {
  const userId = readToken(req.get("authorization"));
  if (!userId) {
    return fail(res, 401, "Sign in again.");
  }
  req.userId = userId;
  next();
}

function fail(res, status, message) {
  res.status(status).json({ message });
}

function sendAuth(res, row) {
  res.json({ token: signToken(row.userId), user: publicUser(row) });
}

function cleanHandle(value) {
  return String(value || "").trim().toLowerCase().replace(/^@/, "");
}

function carJson(row) {
  return {
    id: row.carId,
    brand: row.brand,
    model: row.model,
    variant: row.variant,
    year: row.year,
    engineCc: row.engineCc,
    hp: row.horsepower,
    nm: row.torqueNm,
    photoPath: row.photoUrl || null,
  };
}

function readCar(body) {
  const year = Number(body.year);
  const engineCc = Number(body.engineCc);
  const horsepower = Number(body.horsepower);
  const torqueNm = Number(body.torqueNm);
  const brand = String(body.brand || "").trim();
  const model = String(body.model || "").trim();
  const variant = String(body.variant || "").trim();
  if (!brand || !model || !variant || !year || !engineCc || !horsepower || !torqueNm) {
    return null;
  }
  return {
    brand,
    model,
    variant,
    year,
    engineCc,
    horsepower,
    torqueNm,
    photoUrl: String(body.photoUrl || ""),
  };
}

async function mustUser(userId) {
  const found = await query(`select * from "User" where "userId" = $1`, [userId]);
  return found.rows[0];
}

async function friendIdSet(userId) {
  const rows = await query(`select "friendId" from "Friendship" where "userId" = $1`, [userId]);
  return new Set(rows.rows.map((row) => row.friendId));
}

async function requestSets(userId) {
  const rows = await query(
    `select "fromUserId", "toUserId" from "FriendRequest"
     where "status" = 'pending' and ("fromUserId" = $1 or "toUserId" = $1)`,
    [userId],
  );
  const sent = new Set();
  const received = new Set();
  for (const row of rows.rows) {
    if (row.fromUserId === userId) {
      sent.add(row.toUserId);
    } else {
      received.add(row.fromUserId);
    }
  }
  return { sent, received };
}

async function acceptFriendRequest(row) {
  await query(
    `update "FriendRequest" set "status" = 'accepted' where "friendRequestId" = $1`,
    [row.friendRequestId],
  );
  await query(
    `insert into "Friendship" ("userId", "friendId") values ($1, $2)
     on conflict ("userId", "friendId") do nothing`,
    [row.fromUserId, row.toUserId],
  );
  await query(
    `insert into "Friendship" ("userId", "friendId") values ($1, $2)
     on conflict ("userId", "friendId") do nothing`,
    [row.toUserId, row.fromUserId],
  );
  const accepter = await mustUser(row.toUserId);
  await query(
    `insert into "Notification" ("userId", "title", "message")
     values ($1, 'Friend request', $2)`,
    [row.fromUserId, `${accepter.name} accepted your friend request.`],
  );
}

async function oneClub(id) {
  const found = await query(`select * from "Club" where "clubId" = $1`, [id]);
  return found.rows[0];
}

async function isMember(clubId, userId) {
  const found = await query(
    `select 1 from "ClubMember" where "clubId" = $1 and "userId" = $2`,
    [clubId, userId],
  );
  return found.rowCount > 0;
}

async function clubJson(row) {
  const names = await query(
    `select u."name" from "ClubMember" m
     join "User" u on u."userId" = m."userId"
     where m."clubId" = $1
     order by m."joinedAt"`,
    [row.clubId],
  );
  return {
    id: row.clubId,
    handle: row.handle,
    name: row.name,
    description: row.description,
    isPublic: row.isPublic,
    ownerId: row.ownerId,
    ownerName: row.ownerName,
    isMember: row.isMember === true || row.isMember === "t",
    memberCount: Number(row.memberCount),
    meetCount: 0,
    memberNames: names.rows.map((item) => item.name),
    coverPath: row.coverUrl || null,
  };
}

async function inviteUsername(fromUserId, club, raw) {
  const username = cleanHandle(raw);
  if (!username) {
    return;
  }
  const person = await query(`select * from "User" where "username" = $1`, [username]);
  const to = person.rows[0];
  if (!to || to.userId === fromUserId) {
    return;
  }
  const pending = await query(
    `select 1 from "ClubInvite"
     where "clubId" = $1 and "toUserId" = $2 and "status" = 'pending'`,
    [club.clubId, to.userId],
  );
  if (pending.rowCount > 0) {
    return;
  }
  const invite = await query(
    `insert into "ClubInvite" ("clubId", "fromUserId", "toUserId", "status")
     values ($1,$2,$3,'pending') returning "clubInviteId"`,
    [club.clubId, fromUserId, to.userId],
  );
  const from = await mustUser(fromUserId);
  await query(
    `insert into "Notification" ("userId", "title", "message", "clubInviteId")
     values ($1, 'Club invitation', $2, $3)`,
    [to.userId, `${from.name} invited you to ${club.name}.`, invite.rows[0].clubInviteId],
  );
}

async function oneEvent(id) {
  const found = await query(`select * from "Event" where "eventId" = $1`, [id]);
  return found.rows[0];
}

async function isGoing(eventId, userId) {
  const found = await query(
    `select 1 from "EventParticipant" where "eventId" = $1 and "userId" = $2`,
    [eventId, userId],
  );
  return found.rowCount > 0;
}

async function inviteToEvent(fromUserId, event, raw) {
  const username = cleanHandle(raw);
  if (!username) {
    return;
  }
  const person = await query(`select * from "User" where "username" = $1`, [username]);
  const to = person.rows[0];
  if (!to || to.userId === fromUserId) {
    return;
  }
  await query(
    `insert into "EventInvite" ("eventId", "fromUserId", "toUserId")
     values ($1,$2,$3)
     on conflict ("eventId", "toUserId") do nothing`,
    [event.eventId, fromUserId, to.userId],
  );
  const from = await mustUser(fromUserId);
  await query(
    `insert into "Notification" ("userId", "title", "message", "eventId")
     values ($1, 'Event invitation', $2, $3)`,
    [to.userId, `${from.name} invited you to ${event.name}.`, event.eventId],
  );
}

async function eventJson(row, userId) {
  const stops = await query(
    `select * from "EventStop" where "eventId" = $1 order by "position"`,
    [row.eventId],
  );
  const people = await query(
    `select p.*, u."name" from "EventParticipant" p
     join "User" u on u."userId" = p."userId"
     where p."eventId" = $1
     order by p."joinedAt"`,
    [row.eventId],
  );
  const mine = people.rows.find((person) => person.userId === userId);
  const hostRow = people.rows.find((person) => person.userId === row.hostId);
  return {
    id: row.eventId,
    kind: row.kind,
    name: row.name,
    description: row.description,
    starts: row.startsAt,
    ends: row.endsAt,
    places: stops.rows.map((stop) => ({
      name: stop.name,
      address: stop.address,
      x: Number(stop.latitude),
      y: Number(stop.longitude),
    })),
    isPublic: row.isPublic,
    hostedByMe: row.hostId === userId,
    hostName: row.hostName,
    inMyList: Boolean(mine),
    going: people.rows.length,
    distanceKm: Number(row.distanceKm),
    capacity: row.capacity,
    carLabel: hostRow ? hostRow.carLabel : null,
    myCarLabel: mine ? mine.carLabel : null,
    started: row.started,
    joiners: people.rows
      .filter((person) => person.userId !== row.hostId)
      .map((person) => ({
        userId: person.userId,
        name: person.name,
        carLabel: person.carLabel,
      })),
  };
}

function noteJson(row) {
  return {
    id: row.notificationId,
    title: row.title,
    message: row.message,
    isRead: row.isRead,
    inviteId: row.clubInviteId,
    friendRequestId: row.friendRequestId,
    friendStatus: row.friendStatus || null,
    createdAt: row.createdAt,
  };
}

async function saveLocation(userId, body) {
  const event = await oneEvent(body.eventId);
  if (!event || !event.started) {
    return null;
  }
  if (!(await isGoing(event.eventId, userId))) {
    return null;
  }
  const x = Number(body.mapX);
  const y = Number(body.mapY);
  const speed = Number(body.speedKmh) || 0;
  await query(
    `insert into "DriverLocation" ("eventId", "userId", "latitude", "longitude", "speedKmh")
     values ($1,$2,$3,$4,$5)
     on conflict ("eventId", "userId")
     do update set "latitude" = $3, "longitude" = $4, "speedKmh" = $5, "updatedAt" = now()`,
    [event.eventId, userId, x, y, speed],
  );
  return listLocations(event.eventId);
}

async function listLocations(eventId) {
  const rows = await query(
    `select d.*, u."name" from "DriverLocation" d
     join "User" u on u."userId" = d."userId"
     where d."eventId" = $1`,
    [eventId],
  );
  return rows.rows.map((row) => ({
    eventId: row.eventId,
    name: row.name,
    speedKmh: row.speedKmh,
    mapX: Number(row.latitude),
    mapY: Number(row.longitude),
  }));
}

module.exports = { createApp, saveLocation, listLocations, readToken };

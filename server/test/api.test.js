const { readFileSync } = require("fs");
const path = require("path");
const test = require("node:test");
const assert = require("node:assert/strict");
const { randomUUID } = require("crypto");

const { newDb, DataType } = require("pg-mem");
const request = require("supertest");

const { setPool } = require("../src/db");
const { createApp } = require("../src/app");

function installDatabase() {
  const mem = newDb();
  mem.public.registerFunction({
    name: "gen_random_uuid",
    returns: DataType.uuid,
    impure: true,
    implementation: randomUUID,
  });
  const sql = readFileSync(
    path.join(__dirname, "../../docs/convoya-schema.sql"),
    "utf8",
  );
  const statements = sql
    .split(";")
    .map((part) =>
      part
        .split("\n")
        .filter((line) => !line.trim().startsWith("--") && !line.includes(" ~ "))
        .join("\n")
        .replace(/,\s*\)/g, ")")
        .trim(),
    )
    .filter((part) => part && !part.includes("create extension"));
  for (const statement of statements) {
    mem.public.none(statement);
  }
  const pg = mem.adapters.createPg();
  setPool(new pg.Pool());
  return createApp();
}

test("register, login, club, car, and event", async () => {
  const app = installDatabase();

  const registered = await request(app).post("/api/register").send({
    name: "June",
    email: "June@Email.com",
    username: "june",
    password: "secret1",
  });
  assert.equal(registered.status, 200);
  assert.equal(registered.body.user.email, "june@email.com");
  assert.equal(registered.body.user.username, "june");
  const token = registered.body.token;

  const again = await request(app).post("/api/register").send({
    name: "Other",
    email: "june@email.com",
    username: "other",
    password: "secret1",
  });
  assert.equal(again.status, 409);

  const badLogin = await request(app).post("/api/login").send({
    email: "june@email.com",
    password: "wrong",
  });
  assert.equal(badLogin.status, 401);

  const friend = await request(app).post("/api/register").send({
    name: "Aina Rahman",
    email: "aina@example.com",
    username: "aina",
    password: "secret1",
  });
  const aina = friend.body.token;

  const auth = { Authorization: `Bearer ${token}` };
  const car = await request(app).post("/api/cars").set(auth).send({
    brand: "Honda",
    model: "Accord",
    variant: "CP2",
    year: 2014,
    engineCc: 2400,
    horsepower: 177,
    torqueNm: 223,
  });
  assert.equal(car.status, 201);
  const duplicate = await request(app).post("/api/cars").set(auth).send({
    brand: "Honda",
    model: "Accord",
    variant: "CP2",
    year: 2014,
    engineCc: 2400,
    horsepower: 177,
    torqueNm: 223,
  });
  assert.equal(duplicate.status, 409);

  const club = await request(app).post("/api/clubs").set(auth).send({
    handle: "gostreet",
    name: "GoStreet",
    description: "Weekend drives",
    isPublic: true,
    invites: ["aina"],
  });
  assert.equal(club.status, 201);
  assert.equal(club.body.club.isMember, true);
  assert.equal(club.body.club.memberCount, 1);

  const notes = await request(app)
    .get("/api/notifications")
    .set({ Authorization: `Bearer ${aina}` });
  assert.equal(notes.status, 200);
  assert.equal(notes.body.notifications.length, 1);
  const inviteId = notes.body.notifications[0].inviteId;

  const accepted = await request(app)
    .post(`/api/invites/${inviteId}/accept`)
    .set({ Authorization: `Bearer ${aina}` });
  assert.equal(accepted.status, 200);

  const clubs = await request(app).get("/api/clubs").set(auth);
  assert.equal(clubs.body.clubs[0].memberCount, 2);

  const ownerLeaves = await request(app)
    .post(`/api/clubs/${club.body.club.id}/leave`)
    .set(auth);
  assert.equal(ownerLeaves.status, 400);

  const event = await request(app).post("/api/events").set(auth).send({
    kind: "drive",
    name: "Sunday drive",
    description: "Coast road",
    startsAt: "2026-12-20T09:00:00.000Z",
    isPublic: true,
    carId: car.body.car.id,
    distanceKm: 42,
    places: [
      { name: "Start", address: "A", x: 0.2, y: 0.3 },
      { name: "End", address: "B", x: 0.7, y: 0.6 },
    ],
    invites: ["aina"],
  });
  assert.equal(event.status, 201);
  assert.equal(event.body.event.hostedByMe, true);
  assert.equal(event.body.event.places.length, 2);

  const ainaCar = await request(app).post("/api/cars").set({ Authorization: `Bearer ${aina}` }).send({
    brand: "Mazda",
    model: "3",
    variant: "Skyactiv",
    year: 2019,
    engineCc: 2000,
    horsepower: 155,
    torqueNm: 200,
  });
  const joined = await request(app)
    .post(`/api/events/${event.body.event.id}/join`)
    .set({ Authorization: `Bearer ${aina}` })
    .send({ carId: ainaCar.body.car.id });
  assert.equal(joined.status, 200);

  const hostLeaves = await request(app)
    .post(`/api/events/${event.body.event.id}/leave`)
    .set(auth);
  assert.equal(hostLeaves.status, 400);

  const started = await request(app)
    .post(`/api/events/${event.body.event.id}/start`)
    .set(auth);
  assert.equal(started.status, 200);

  const listed = await request(app).get("/api/events").set(auth);
  const saved = listed.body.events.find((item) => item.id === event.body.event.id);
  assert.equal(saved.started, true);
  assert.equal(saved.going, 2);
  assert.equal(saved.joiners[0].name, "Aina Rahman");

  const added = await request(app)
    .post("/api/friends")
    .set(auth)
    .send({ username: "aina" });
  assert.equal(added.status, 201);
  const people = await request(app).get("/api/people?q=aina").set(auth);
  assert.equal(people.body.people.length, 1);
  assert.equal(people.body.people[0].isFriend, true);

  const extra = await request(app)
    .post(`/api/clubs/${club.body.club.id}/invites`)
    .set(auth)
    .send({ invites: ["missing"] });
  assert.equal(extra.status, 200);

  const renamed = await request(app)
    .patch("/api/me")
    .set(auth)
    .send({ name: "June Lee" });
  assert.equal(renamed.status, 200);
  assert.equal(renamed.body.user.name, "June Lee");

  const noPhoto = await request(app).post("/api/photos");
  assert.equal(noPhoto.status, 401);
  const emptyPhoto = await request(app).post("/api/photos").set(auth);
  assert.equal(emptyPhoto.status, 400);
});

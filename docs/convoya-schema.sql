create extension if not exists pgcrypto;

create table "User" (
  "userId" uuid primary key default gen_random_uuid(),
  "name" varchar(80) not null,
  "email" varchar(320) not null unique,
  "username" varchar(20) not null unique,
  "passwordHash" varchar(255) not null,
  "photoUrl" varchar(2048) not null default '',
  "createdAt" timestamptz not null default now(),
  "updatedAt" timestamptz not null default now(),
  constraint "User_email_lowercase" check ("email" = lower("email")),
  constraint "User_username_shape" check ("username" ~ '^[a-z0-9_]{3,20}$')
);

create table "PasswordReset" (
  "resetId" uuid primary key default gen_random_uuid(),
  "userId" uuid not null references "User" ("userId") on delete restrict,
  "tokenHash" varchar(255) not null,
  "expiresAt" timestamptz not null,
  "usedAt" timestamptz
);

create table "Car" (
  "carId" uuid primary key default gen_random_uuid(),
  "userId" uuid not null references "User" ("userId") on delete restrict,
  "brand" varchar(80) not null,
  "model" varchar(80) not null,
  "variant" varchar(80) not null,
  "year" integer not null,
  "engineCc" integer not null,
  "horsepower" integer not null,
  "torqueNm" integer not null,
  "photoUrl" varchar(2048) not null default '',
  constraint "Car_unique_variant" unique ("userId", "brand", "model", "variant")
);

create table "Friendship" (
  "friendshipId" uuid primary key default gen_random_uuid(),
  "userId" uuid not null references "User" ("userId") on delete restrict,
  "friendId" uuid not null references "User" ("userId") on delete restrict,
  "createdAt" timestamptz not null default now(),
  constraint "Friendship_not_self" check ("userId" <> "friendId"),
  constraint "Friendship_unique_pair" unique ("userId", "friendId")
);

create table "Club" (
  "clubId" uuid primary key default gen_random_uuid(),
  "ownerId" uuid not null references "User" ("userId") on delete restrict,
  "handle" varchar(20) not null unique,
  "name" varchar(80) not null,
  "description" text not null default '',
  "isPublic" boolean not null,
  "coverUrl" varchar(2048) not null default '',
  "createdAt" timestamptz not null default now(),
  constraint "Club_handle_shape" check ("handle" ~ '^[a-z0-9_]{3,20}$')
);

create table "ClubMember" (
  "clubMemberId" uuid primary key default gen_random_uuid(),
  "clubId" uuid not null references "Club" ("clubId") on delete cascade,
  "userId" uuid not null references "User" ("userId") on delete restrict,
  "role" varchar(10) not null,
  "joinedAt" timestamptz not null default now(),
  constraint "ClubMember_role" check ("role" in ('owner', 'member')),
  constraint "ClubMember_unique_user" unique ("clubId", "userId")
);

create table "ClubInvite" (
  "clubInviteId" uuid primary key default gen_random_uuid(),
  "clubId" uuid not null references "Club" ("clubId") on delete cascade,
  "fromUserId" uuid not null references "User" ("userId") on delete restrict,
  "toUserId" uuid not null references "User" ("userId") on delete restrict,
  "status" varchar(10) not null,
  "createdAt" timestamptz not null default now(),
  constraint "ClubInvite_status" check ("status" in ('pending', 'accepted', 'declined'))
);

create unique index "ClubInvite_one_pending"
  on "ClubInvite" ("clubId", "toUserId")
  where "status" = 'pending';

create table "Event" (
  "eventId" uuid primary key default gen_random_uuid(),
  "hostId" uuid not null references "User" ("userId") on delete restrict,
  "kind" varchar(10) not null,
  "name" varchar(120) not null,
  "description" text not null default '',
  "startsAt" timestamptz not null,
  "endsAt" timestamptz,
  "isPublic" boolean not null,
  "capacity" integer,
  "distanceKm" numeric(8, 2) not null default 0,
  "started" boolean not null default false,
  "createdAt" timestamptz not null default now(),
  constraint "Event_kind" check ("kind" in ('car_meet', 'drive')),
  constraint "Event_capacity" check ("capacity" is null or "capacity" >= 2),
  constraint "Event_schedule" check (
    ("kind" = 'car_meet' and "endsAt" is not null and "endsAt" > "startsAt")
    or ("kind" = 'drive' and ("endsAt" is null or "endsAt" > "startsAt"))
  )
);

create table "EventStop" (
  "stopId" uuid primary key default gen_random_uuid(),
  "eventId" uuid not null references "Event" ("eventId") on delete cascade,
  "position" integer not null,
  "name" varchar(160) not null,
  "address" varchar(300) not null default '',
  "latitude" numeric(9, 6) not null,
  "longitude" numeric(9, 6) not null,
  constraint "EventStop_position" check ("position" >= 1),
  constraint "EventStop_latitude" check ("latitude" between -90 and 90),
  constraint "EventStop_longitude" check ("longitude" between -180 and 180),
  constraint "EventStop_unique_position" unique ("eventId", "position")
);

create table "EventParticipant" (
  "participantId" uuid primary key default gen_random_uuid(),
  "eventId" uuid not null references "Event" ("eventId") on delete cascade,
  "userId" uuid not null references "User" ("userId") on delete restrict,
  "carId" uuid not null references "Car" ("carId") on delete restrict,
  "carLabel" varchar(160) not null,
  "joinedAt" timestamptz not null default now(),
  constraint "EventParticipant_unique_user" unique ("eventId", "userId")
);

create table "EventInvite" (
  "eventInviteId" uuid primary key default gen_random_uuid(),
  "eventId" uuid not null references "Event" ("eventId") on delete cascade,
  "fromUserId" uuid not null references "User" ("userId") on delete restrict,
  "toUserId" uuid not null references "User" ("userId") on delete restrict,
  "createdAt" timestamptz not null default now(),
  constraint "EventInvite_unique_person" unique ("eventId", "toUserId")
);

create table "DriverLocation" (
  "eventId" uuid not null references "Event" ("eventId") on delete cascade,
  "userId" uuid not null references "User" ("userId") on delete restrict,
  "latitude" numeric(9, 6) not null,
  "longitude" numeric(9, 6) not null,
  "speedKmh" integer not null,
  "updatedAt" timestamptz not null default now(),
  primary key ("eventId", "userId"),
  constraint "DriverLocation_latitude" check ("latitude" between -90 and 90),
  constraint "DriverLocation_longitude" check ("longitude" between -180 and 180),
  constraint "DriverLocation_speed" check ("speedKmh" >= 0)
);

create table "FriendRequest" (
  "friendRequestId" uuid primary key default gen_random_uuid(),
  "fromUserId" uuid not null references "User" ("userId") on delete restrict,
  "toUserId" uuid not null references "User" ("userId") on delete restrict,
  "status" varchar(20) not null default 'pending',
  "createdAt" timestamptz not null default now(),
  constraint "FriendRequest_not_self" check ("fromUserId" <> "toUserId"),
  constraint "FriendRequest_status" check ("status" in ('pending', 'accepted', 'declined')),
  constraint "FriendRequest_unique_pair" unique ("fromUserId", "toUserId")
);

create table "Notification" (
  "notificationId" uuid primary key default gen_random_uuid(),
  "userId" uuid not null references "User" ("userId") on delete restrict,
  "title" varchar(120) not null,
  "message" text not null,
  "isRead" boolean not null default false,
  "clubInviteId" uuid references "ClubInvite" ("clubInviteId") on delete set null,
  "friendRequestId" uuid references "FriendRequest" ("friendRequestId") on delete set null,
  "eventId" uuid references "Event" ("eventId") on delete set null,
  "createdAt" timestamptz not null default now()
);

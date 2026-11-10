# Convoya

iOS app for people who travel together in more than one car.

This folder is the Flutter app. The project is still in **Stage A: the phone screens only**. Lists on the screens come from sample data written in Dart. There is no server yet.

## 给你的说明

这是毕业设计的第一阶段，只做 iPhone 界面。

- 每个页面的假数据，就写在那个页面的 Dart 文件顶部。
- 搜这句就能找到：`MOCK DATA ONLY`
- 登录不连服务器。邮箱格式正确，密码至少 6 位，就能进首页。
- 加入车队的演示邀请码是 `CAMERON`。
- 关掉 App 后，新注册的账号、新建的车队都会消失。这是正常的，因为还没有数据库。
- 代码尽量用普通的 `StatefulWidget` 和 `setState`。登录用户用了 Riverpod，因为登录页和首页要共用同一个人。

应用名字要改两个地方：

1. `lib/app/app_constants.dart` 里的 `appName`（App 里面显示的名字）
2. `ios/Runner/Info.plist` 里的 `CFBundleDisplayName`（手机桌面上的名字）

## Run on the iPhone Simulator

Flutter is installed at `~/development/flutter`. A line in `~/.zshrc` adds it to your PATH. Open a new terminal, then:

```bash
cd ~/Documents/APU/Convoya/convoy_app
open -a Simulator
flutter run
```

If more than one device is listed, pick the simulator:

```bash
flutter devices
flutter run -d "iPhone 18 Pro"
```

`flutter doctor` may warn that Android is missing. This app is iOS only, so that warning can be ignored.

## Demo login

- Email: any address, for example `june@example.com`
- Password: at least 6 characters, for example `123456`
- The home screen uses the part before `@` as the name.

Create an account on the Register screen if you want the home screen to use a full name.

## Sample data

| Screen | File | List |
| --- | --- | --- |
| Convoys | `lib/features/convoy/convoy_screen.dart` | `mockConvoys` |
| Members and map pins | `lib/features/convoy/convoy_detail_screen.dart` | `mockMembers` |
| Join code | `lib/features/convoy/join_convoy_screen.dart` | `mockInviteCodes` |
| Trips | `lib/features/trip/trip_screen.dart` | `mockTrips` |
| Ideas for stops | `lib/features/recommendation/recommendation_screen.dart` | `mockRecommendations` |
| Notifications | `lib/features/notification/notification_screen.dart` | `mockNotifications` |
| Home activity | `lib/features/home/home_screen.dart` | `mockActivities` |

Create, Join, and Plan a trip add to these lists. The map and the walkie-talkie button change the screen only. They do not use GPS or a microphone yet.

## Folder map

```text
lib/
  main.dart                 starts the app
  app/                      theme, colours are used from here, routes
  core/widgets/             buttons, cards, text fields
  features/                 one folder per part of the app
```

Routes are listed in `lib/app/app_router.dart`.

## Checks

```bash
flutter analyze
flutter test
```

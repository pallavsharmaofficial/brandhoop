import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/env.dart';
import 'data/demo_seed.dart';
import 'data/live_shop.dart';
import 'data/repositories.dart';
import 'services/app_services.dart';
import 'services/auth_service.dart';
import 'services/app_updater.dart';
import 'services/firebase_boot.dart';
import 'services/owner_session.dart';
import 'services/payment_gateway.dart';
import 'services/reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('hi');
  await initializeDateFormatting('en_IN');
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final Repositories repos = Repositories.local(prefs);
  if (AppEnv.demo) {
    await DemoSeed.populate(repos, DateTime.now());
  } else {
    // The public storefront: whatever the shop has published, never sample data.
    await LiveShop.apply(repos, await LiveShop.load(prefs));
  }

  final AppServices services = AppServices.create(
    repos: repos,
    auth: LocalAuthService(repos.users, prefs),
    gateway: MockPaymentGateway(),
  );
  // Let go of stock held by orders nobody paid for or came to collect.
  if (AppEnv.demo) unawaited(services.orders.expireStale());
  if (AppEnv.demo) unawaited(services.emi.runAutopay());

  // Owner reminders: scheduled again on every start so the tips stay fresh and
  // the times survive a phone restart.
  // The cloud inbox (Android app only, and only if the build has a Firebase project).
  await FirebaseBoot.init();
  final ReminderService reminders = ReminderService(prefs);
  final OwnerSession owner = OwnerSession(reminders);
  unawaited(owner.restore());
  unawaited(reminders.reschedule(hindi: (prefs.getString('bh.lang') ?? 'hi') == 'hi'));

  final AppUpdater? updater = AppUpdater.supported && AppEnv.live ? AppUpdater(prefs) : null;
  if (updater != null) await updater.loadInstalled();

  runApp(MultiRepositoryProvider(
    providers: <RepositoryProvider<dynamic>>[
      RepositoryProvider<ReminderService>.value(value: reminders),
      RepositoryProvider<OwnerSession>.value(value: owner),
      RepositoryProvider<AppUpdater?>.value(value: updater),
    ],
    child: BrandhoopApp(
      services: services,
      prefs: prefs,
      updater: updater,
    ),
  ));
}

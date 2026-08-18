import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'screens/home_screen.dart';
import 'screens/lobby_screen.dart';
import 'screens/role_reveal_screen.dart';
import 'screens/game_screen.dart';
import 'screens/game_over_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/sala/:roomId',
      builder: (context, state) {
        final roomId = state.pathParameters['roomId']!;
        return LobbyScreen(roomId: roomId);
      },
    ),
    GoRoute(
      path: '/sala/:roomId/rol',
      builder: (context, state) {
        final roomId = state.pathParameters['roomId']!;
        return RoleRevealScreen(roomId: roomId);
      },
    ),
    GoRoute(
      path: '/sala/:roomId/juego',
      builder: (context, state) {
        final roomId = state.pathParameters['roomId']!;
        return GameScreen(roomId: roomId);
      },
    ),
    GoRoute(
      path: '/sala/:roomId/fin',
      builder: (context, state) {
        final roomId = state.pathParameters['roomId']!;
        return GameOverScreen(roomId: roomId);
      },
    ),
  ],
  errorBuilder: (context, state) => Scaffold(
    body: Center(child: Text('Página no encontrada: ${state.error}')),
  ),
);

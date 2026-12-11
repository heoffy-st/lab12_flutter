import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'features/chat/presentation/chat_page.dart';
import 'features/chat/presentation/chat_cubit.dart';

class NovaApp extends StatelessWidget {
  const NovaApp({super.key});

  @override
  Widget build(BuildContext context) {
    const violet = Color(0xFF8B5CF6);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NOVA AI',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: violet, brightness: Brightness.light),
        scaffoldBackgroundColor: const Color(0xFFF8F7FB),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF8F7FB)),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: violet, brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF101014),
      ),
      themeMode: ThemeMode.system,
      home: BlocBuilder<ChatCubit, ChatState>(
        builder: (context, state) => const ChatPage(),
      ),
    );
  }
}

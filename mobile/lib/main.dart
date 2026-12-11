import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'app.dart';
import 'features/chat/data/chat_repository.dart';
import 'features/chat/presentation/chat_cubit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    RepositoryProvider(
      create: (_) => ChatRepository(),
      child: BlocProvider(
        create: (context) => ChatCubit(context.read<ChatRepository>())..loadChats(),
        child: const NovaApp(),
      ),
    ),
  );
}

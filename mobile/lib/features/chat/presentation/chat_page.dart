import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'chat_cubit.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final input = TextEditingController();
  final scroll = ScrollController();

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ChatCubit>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('NOVA AI', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          PopupMenuButton<String>(
            onSelected: cubit.setMode,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'default', child: Text('Обычный помощник')),
              PopupMenuItem(value: 'tutor', child: Text('Преподаватель')),
              PopupMenuItem(value: 'developer', child: Text('Программист')),
              PopupMenuItem(value: 'writer', child: Text('Автор текстов')),
              PopupMenuItem(value: 'translator', child: Text('Переводчик')),
            ],
            icon: const Icon(Icons.tune),
          ),
          IconButton(onPressed: cubit.newChat, icon: const Icon(Icons.add_comment_outlined), tooltip: 'Новый чат'),
          IconButton(onPressed: () => _showHistory(context), icon: const Icon(Icons.history), tooltip: 'История'),
        ],
      ),
      body: BlocBuilder<ChatCubit, ChatState>(
        builder: (context, state) => Column(
          children: [
            if (state.error.isNotEmpty)
              MaterialBanner(
                content: Text(state.error),
                actions: [TextButton(onPressed: () => cubit.loadChats(), child: const Text('Повторить'))],
              ),
            Expanded(
              child: state.messages.isEmpty
                ? const _Welcome()
                : ListView.builder(
                    controller: scroll,
                    padding: const EdgeInsets.all(16),
                    itemCount: state.messages.length,
                    itemBuilder: (_, i) {
                      final message = state.messages[i];
                      final user = message['role'] == 'user';
                      return Align(
                        alignment: user ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 340),
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: user ? Theme.of(context).colorScheme.primaryContainer : Theme.of(context).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: SelectableText((message['content'] ?? '').toString()),
                        ),
                      );
                    },
                  ),
            ),
            if (state.sending) const LinearProgressIndicator(),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: input,
                        minLines: 1,
                        maxLines: 5,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(cubit, state.sending),
                        decoration: InputDecoration(
                          hintText: 'Спросите что-нибудь...',
                          filled: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: state.sending ? null : () => _send(cubit, state.sending),
                      icon: const Icon(Icons.arrow_upward),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _send(ChatCubit cubit, bool sending) {
    if (sending) return;
    final text = input.text;
    if (text.trim().isEmpty) return;
    input.clear();
    cubit.send(text);
  }

  void _showHistory(BuildContext context) {
    final cubit = context.read<ChatCubit>();
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: BlocBuilder<ChatCubit, ChatState>(
          bloc: cubit,
          builder: (context, state) {
            if (state.loading) return const Center(child: CircularProgressIndicator());
            if (state.chats.isEmpty) return const Padding(padding: EdgeInsets.all(24), child: Text('История пока пуста'));
            return ListView(
              shrinkWrap: true,
              children: state.chats.map((chat) => ListTile(
                leading: const Icon(Icons.chat_bubble_outline),
                title: Text(chat['title']?.toString() ?? 'Чат'),
                onTap: () {
                  Navigator.pop(context);
                  cubit.openChat(chat['id'] as String);
                },
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await cubit.repository.deleteChat(chat['id'] as String);
                    await cubit.loadChats();
                  },
                ),
              )).toList(),
            );
          },
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: 52, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 18),
          const Text('Чем могу помочь?', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Задайте вопрос — NOVA AI поможет разобраться.', textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    ),
  );
}

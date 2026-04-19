import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  List bookmarks = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchBookmarks();
  }

  Future<void> fetchBookmarks() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final res = await Supabase.instance.client
        .from('bookmarks')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    setState(() {
      bookmarks = res;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bookmarks')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : bookmarks.isEmpty
          ? const Center(child: Text("No bookmarks yet"))
          : ListView.builder(
        itemCount: bookmarks.length,
        itemBuilder: (_, i) {
          final b = bookmarks[i];

          return ListTile(
            title: Text("Book: ${b['book_id']}"),
            subtitle: Text("Page: ${b['page_number']}"),
            onTap: () {
              context.go(
                  '/reader/${b['book_id']}/${b['page_number']}');
            },
          );
        },
      ),
    );
  }
}
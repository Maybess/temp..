// ... (다른 코드는 동일)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:untitled/themes/colors.dart';
import 'package:untitled/themes/styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:untitled/models/post.dart';
import 'package:untitled/community/free_detail_page.dart';
import 'package:untitled/community/free_create_page.dart';

class FreePostTab extends StatefulWidget {
  const FreePostTab({super.key});

  @override
  State<FreePostTab> createState() => _FreePostTabState();
}

class _FreePostTabState extends State<FreePostTab> {
  void _navigateToCreatePage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CreateFreePost()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('free_posts')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('오류가 발생했습니다: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                '아직 게시글이 없어요.\n첫 번째 글을 작성해보세요!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          // --- (수정) Firestore 문서 ID를 함께 사용하기 위해 로직 변경 ---
          final postDocs = snapshot.data!.docs;

          return Container(
            color: white,
            child: ListView.separated(
              itemCount: postDocs.length,
              itemBuilder: (context, index) {
                final doc = postDocs[index];
                final data = doc.data() as Map<String, dynamic>;
                final post = Post(
                  postId: data['postId'] ?? 0,
                  title: data['title'] ?? '',
                  writer: data['writer'] ?? '익명',
                  date: data['date'] ?? '00/00',
                  time: data['time'] ?? '00:00',
                  contents: data['contents'] ?? '',
                  commentCount: data['commentCount'] ?? 0,
                );

                return InkWell(
                  child: FreePostListItem(post: post),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FreePostDetailPage(
                          post: post,
                          firestoreDocId: doc.id, // Firestore 문서 ID 전달
                        ),
                      ),
                    );
                  },
                );
              },
              separatorBuilder: (context, index) =>
                  Divider(height: 1, color: grey_seperating_line),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToCreatePage,
        backgroundColor: black,
        shape: const CircleBorder(),
        child: const Icon(Icons.edit, color: Colors.white),
      ),
    );
  }
}

class FreePostListItem extends StatelessWidget {
  final Post post;
  const FreePostListItem({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(post.title,
              style: boldBlack16,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          SizedBox(height: 4.h),
          Text(post.contents,
              style: mediumBlack14,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          SizedBox(height: 8.h),
          Row(
            children: [
              Text(post.date, style: mediumGrey13),
              SizedBox(width: 10.w),
              Text('|', style: mediumGrey13),
              SizedBox(width: 10.w),
              Text(post.writer, style: mediumGrey13)
            ],
          )
        ],
      ),
    );
  }
}

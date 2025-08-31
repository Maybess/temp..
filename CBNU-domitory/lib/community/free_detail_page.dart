import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:untitled/themes/colors.dart';
import 'package:untitled/themes/styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:untitled/models/post.dart';
import 'package:untitled/models/comment.dart';
import 'package:untitled/common/grey_filled_text_field.dart';
import 'package:fluttertoast/fluttertoast.dart';

class FreePostDetailPage extends StatefulWidget {
  final Post post;
  final String firestoreDocId; // 목록에서 전달받을 Firestore 문서 ID

  const FreePostDetailPage({
    super.key,
    required this.post,
    required this.firestoreDocId,
  });

  @override
  State<FreePostDetailPage> createState() => _FreePostDetailPageState();
}

class _FreePostDetailPageState extends State<FreePostDetailPage> {
  final _commentController = TextEditingController();
  String? _currentUserName;
  bool _isUserDataLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCurrentUserData();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _fetchCurrentUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (userDoc.exists && userDoc.data() != null) {
          setState(() {
            _currentUserName = userDoc.data()!['username'];
          });
        }
      } catch (e) {
        print("사용자 정보 가져오기 실패: $e");
        _currentUserName = '익명';
      }
    } else {
      _currentUserName = '익명';
    }
    setState(() {
      _isUserDataLoading = false;
    });
  }

  Future<void> _addComment() async {
    if (_commentController.text.isEmpty) {
      showToast("댓글을 입력해주세요.");
      return;
    }
    FocusScope.of(context).unfocus();
    try {
      await FirebaseFirestore.instance
          .collection('free_posts')
          .doc(widget.firestoreDocId) // post.postId 대신 전달받은 문서 ID 사용
          .collection('comments')
          .add({
        'postId': widget.post.postId,
        'commentId': DateTime.now().millisecondsSinceEpoch,
        'contents': _commentController.text,
        'userId': _currentUserName ?? '익명',
        'timestamp': FieldValue.serverTimestamp(),
        'subComments': [],
      });
      _commentController.clear();
    } catch (e) {
      print("댓글 추가 오류: $e");
      showToast("댓글 작성에 실패했습니다.");
    }
  }

  // --- (추가) 게시글 삭제 함수 ---
  Future<void> _deletePost() async {
    try {
      await FirebaseFirestore.instance
          .collection('free_posts')
          .doc(widget.firestoreDocId)
          .delete();

      showToast("게시글이 삭제되었습니다.");
      if(mounted) {
        Navigator.pop(context); // 이전 화면으로 이동
      }
    } catch (e) {
      showToast("게시글 삭제에 실패했습니다.");
      print("게시글 삭제 오류: $e");
    }
  }

  // --- (추가) 더보기 버튼 클릭 시 BottomSheet를 보여주는 함수 ---
  void _showOptionsBottomSheet() {
    // 현재 사용자가 게시글 작성자인지 확인
    final bool isAuthor = widget.post.writer == _currentUserName;

    showModalBottomSheet(
      context: context,
      backgroundColor: white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Wrap(
          children: <Widget>[
            if (isAuthor)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('게시글 삭제', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context); // BottomSheet 닫기
                  // 삭제 확인 다이얼로그 띄우기
                  showDialog(
                    context: context,
                    builder: (BuildContext dialogContext) {
                      return AlertDialog(
                        title: const Text('게시글 삭제'),
                        content: const Text('정말로 이 게시글을 삭제하시겠습니까?'),
                        actions: <Widget>[
                          TextButton(
                            child: const Text('취소'),
                            onPressed: () {
                              Navigator.of(dialogContext).pop(); // 다이얼로그 닫기
                            },
                          ),
                          TextButton(
                            child: const Text('삭제', style: TextStyle(color: Colors.red)),
                            onPressed: () {
                              Navigator.of(dialogContext).pop(); // 다이얼로그 닫기
                              _deletePost(); // 삭제 함수 호출
                            },
                          ),
                        ],
                      );
                    },
                  );
                },
              )
            else
              ListTile(
                leading: const Icon(Icons.send_outlined),
                title: const Text('쪽지 보내기'),
                onTap: () {
                  // TODO: 쪽지 보내기 기능 구현
                  Navigator.pop(context);
                  showToast('${widget.post.writer}님에게 쪽지를 보냅니다. (구현 필요)');
                },
              ),
            ListTile(
              leading: const Icon(Icons.report_gmailerrorred_outlined),
              title: const Text('신고하기'),
              onTap: () {
                // TODO: 신고하기 기능 구현
                Navigator.pop(context);
                showToast('이 게시글을 신고합니다. (구현 필요)');
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: white,
      appBar: AppBar(
          backgroundColor: white,
          surfaceTintColor: white,
          title: Text('자유게시판', style: boldBlack16),
          centerTitle: true,
          actions: [
            // (수정) 더보기 버튼에 함수 연결
            if (!_isUserDataLoading) // 사용자 정보 로딩이 끝나면 버튼 표시
              IconButton(
                icon: Icon(Icons.more_vert_rounded, color: black, size: 24),
                onPressed: _showOptionsBottomSheet,
              )
          ]
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                  children: [
                                    SizedBox(
                                        width: 36.w,
                                        height: 36.w,
                                        child: Image.asset('assets/profile_man.png')
                                    ),
                                    SizedBox(width: 6.w),
                                    Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(widget.post.writer, style: boldBlack14),
                                          Text('${widget.post.date} ${widget.post.time}', style: mediumGrey13)
                                        ]
                                    )
                                  ]
                              ),
                              SizedBox(height: 16.h),
                              Text(widget.post.title, style: boldBlack16),
                              SizedBox(height: 4.h),
                              Text(widget.post.contents, style: mediumBlack14),
                              SizedBox(height: 24.h),
                            ]
                        ),
                      ),
                      Container(
                          width: double.infinity,
                          height: 1.h,
                          color: grey_seperating_line
                      ),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('free_posts')
                            .doc(widget.firestoreDocId)
                            .collection('comments')
                            .orderBy('timestamp', descending: false)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: Padding(
                              padding: EdgeInsets.all(20.0),
                              child: CircularProgressIndicator(),
                            ));
                          }
                          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                            return Padding(
                              padding: EdgeInsets.symmetric(vertical: 40.h),
                              child: Center(
                                child: Column(
                                  children: [
                                    Icon(Icons.comments_disabled_outlined, size: 56, color: grey_seperating_line),
                                    SizedBox(height: 6.h),
                                    Text('첫 댓글을 작성해보세요.', style: mediumGrey14)
                                  ],
                                ),
                              ),
                            );
                          }

                          final comments = snapshot.data!.docs.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final timestamp = data['timestamp'] as Timestamp?;

                            final subCommentsData = data['subComments'] as List<dynamic>? ?? [];
                            final subComments = subCommentsData.map((subData) {
                              final subTimestamp = subData['timestamp'] as Timestamp?;
                              return Comment(
                                postId: subData['postId'],
                                commentId: subData['commentId'],
                                contents: subData['contents'],
                                dateTime: subTimestamp?.toDate() ?? DateTime.now(),
                                userId: subData['userId'],
                                subComments: [],
                              );
                            }).toList();

                            return Comment(
                              postId: data['postId'] ?? 0,
                              commentId: data['commentId'] ?? 0,
                              userId: data['userId'] ?? '익명',
                              contents: data['contents'] ?? '',
                              dateTime: timestamp?.toDate() ?? DateTime.now(),
                              subComments: subComments,
                            );
                          }).toList();

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                  padding: EdgeInsets.only(left: 18.w, top: 16.h, right: 18.w),
                                  child: Row(
                                      children: [
                                        Text('댓글', style: boldBlack14),
                                        SizedBox(width: 4.w),
                                        Text('${comments.length}', style: mediumGrey14)
                                      ]
                                  )
                              ),
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                                itemCount: comments.length,
                                itemBuilder: (context, index) {
                                  return CommentsItem(
                                    post: widget.post,
                                    comment: comments[index],
                                    currentUserName: _currentUserName ?? '익명',
                                    firestoreDocId: snapshot.data!.docs[index].id,
                                  );
                                },
                                separatorBuilder: (context, index) => Divider(height: 1, color: grey_seperating_line),
                              ),
                            ],
                          );
                        },
                      ),
                    ]
                ),
              ),
            ),
            AbsorbPointer(
              absorbing: _isUserDataLoading,
              child: Padding(
                  padding: EdgeInsets.only(left: 16.w, right: 16.w, bottom: 10.h, top: 10.h),
                  child: Row(
                      children: [
                        Expanded(
                            child: GreyFilledTextField(
                              controller: _commentController,
                              name: _isUserDataLoading ? '로딩 중...' : '댓글을 입력하세요',
                              inputType: TextInputType.text,
                            )
                        ),
                        SizedBox(width: 4.w),
                        InkWell(
                            onTap: _addComment,
                            child: Container(
                                decoration: BoxDecoration(
                                    color: _isUserDataLoading ? black40 : black,
                                    borderRadius: BorderRadius.circular(20)
                                ),
                                child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                                    child: Icon(
                                        Icons.arrow_upward_rounded,
                                        color: white,
                                        size: 28
                                    )
                                )
                            )
                        )
                      ]
                  )
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CommentsItem extends StatefulWidget {
  final Post post;
  final Comment comment;
  final String currentUserName;
  final String firestoreDocId;

  const CommentsItem({
    super.key,
    required this.post,
    required this.comment,
    required this.currentUserName,
    required this.firestoreDocId,
  });

  @override
  State<CommentsItem> createState() => _CommentsItemState();
}

class _CommentsItemState extends State<CommentsItem> {
  final _replyController = TextEditingController();
  bool _isReplying = false;

  Future<void> _addSubComment() async {
    if (_replyController.text.isEmpty) {
      showToast("답글을 입력해주세요.");
      return;
    }
    FocusScope.of(context).unfocus();

    try {
      final newSubComment = {
        'postId': widget.post.postId,
        'commentId': DateTime.now().millisecondsSinceEpoch,
        'contents': _replyController.text,
        'userId': widget.currentUserName,
        'timestamp': Timestamp.now(),
        'subComments': [],
      };

      await FirebaseFirestore.instance
          .collection('free_posts')
          .doc(widget.post.postId.toString())
          .collection('comments')
          .doc(widget.firestoreDocId)
          .update({
        'subComments': FieldValue.arrayUnion([newSubComment])
      });

      _replyController.clear();
      setState(() {
        _isReplying = false;
      });
    } catch (e) {
      print("답글 추가 오류: $e");
      showToast("답글 작성에 실패했습니다.");
    }
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: EdgeInsets.symmetric(vertical: 14.h),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                  children: [
                    SizedBox(width: 28.w, height: 28.h, child: Image.asset('assets/profile_man.png')),
                    SizedBox(width: 8.w),
                    Text(widget.comment.userId, style: boldBlack14),
                    SizedBox(width: 8.w),
                    Text(getTimeAgo(widget.comment.dateTime), style: mediumGrey14)
                  ]
              ),
              SizedBox(height: 8.h),
              Padding(
                padding: EdgeInsets.only(left: 36.w),
                child: Text(widget.comment.contents, style: mediumBlack14),
              ),
              SizedBox(height: 8.h),
              Padding(
                padding: EdgeInsets.only(left: 36.w),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _isReplying = !_isReplying;
                    });
                  },
                  child: Text('답글 달기', style: mediumGrey13),
                ),
              ),
              if (widget.comment.subComments.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(left: 24.w, top: 8.h),
                  child: ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: widget.comment.subComments.length,
                    itemBuilder: (context, index) {
                      return SubCommentItem(comment: widget.comment.subComments[index]);
                    },
                  ),
                ),
              if (_isReplying)
                Padding(
                  padding: EdgeInsets.only(left: 36.w, top: 10.h),
                  child: Row(
                    children: [
                      Expanded(
                        child: GreyFilledTextField(
                          controller: _replyController,
                          name: '답글 입력...',
                          inputType: TextInputType.text,
                        ),
                      ),
                      SizedBox(width: 4.w),
                      InkWell(
                        onTap: _addSubComment,
                        child: Container(
                          decoration: BoxDecoration(color: black, borderRadius: BorderRadius.circular(20)),
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                            child: Icon(Icons.arrow_upward_rounded, color: white, size: 28),
                          ),
                        ),
                      )
                    ],
                  ),
                ),
            ]
        )
    );
  }
}

class SubCommentItem extends StatelessWidget {
  final Comment comment;
  const SubCommentItem({super.key, required this.comment});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 4.h, bottom: 8.h),
      child: Container(
          decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(10)
          ),
          child: Padding(
              padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 16.w),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        children: [
                          SizedBox(width: 28.w, height: 28.h, child: Image.asset('assets/profile_man.png')),
                          SizedBox(width: 8.w),
                          Text(comment.userId, style: boldBlack14),
                          SizedBox(width: 8.w),
                          Text(getTimeAgo(comment.dateTime), style: mediumGrey14)
                        ]
                    ),
                    SizedBox(height: 8.h),
                    Padding(
                      padding: EdgeInsets.only(left: 36.w),
                      child: Text(comment.contents, style: mediumBlack14),
                    )
                  ]
              )
          )
      ),
    );
  }
}

String getTimeAgo(DateTime dateTime) {
  Duration diff = DateTime.now().difference(dateTime);

  if(diff.inSeconds < 60){
    return '방금 전';
  } else if(diff.inMinutes<60) {
    return '${diff.inMinutes}분 전';
  } else if(diff.inHours<24) {
    return '${diff.inHours}시간 전';
  } else if(diff.inDays<7) {
    return '${diff.inDays}일 전';
  } else {
    return "${dateTime.year}.${dateTime.month.toString().padLeft(2, '0')}.${dateTime.day.toString().padLeft(2, '0')}";
  }
}

void showToast(String message) {
  Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 1,
      backgroundColor: Colors.black.withOpacity(0.7),
      textColor: Colors.white,
      fontSize: 16.0
  );
}

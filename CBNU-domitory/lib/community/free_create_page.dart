import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Firebase Auth import 추가
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:untitled/themes/colors.dart';
import 'package:untitled/themes/styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:untitled/common/custom_text_field.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';

class CreateFreePost extends StatefulWidget {
  const CreateFreePost({super.key});

  @override
  State<CreateFreePost> createState() => _CreateFreePostState();
}

class _CreateFreePostState extends State<CreateFreePost> {
  final _titleController = TextEditingController();
  final _contentsController = TextEditingController();
  int _currentTitleLength = 0;
  int _currentContentsLength = 0;

  final ImagePicker _picker = ImagePicker();
  List<XFile> _images = [];
  bool _isUploading = false;

  // --- (추가) 현재 사용자 정보 저장을 위한 변수 ---
  String? _currentUserName;
  bool _isUserDataLoading = true;
  // -------------------------------------------

  @override
  void initState() {
    super.initState();
    _fetchCurrentUserData(); // 페이지 시작 시 사용자 정보 가져오기

    _titleController.addListener(() {
      setState(() {
        _currentTitleLength = _titleController.text.length;
      });
    });
    _contentsController.addListener(() {
      setState(() {
        _currentContentsLength = _contentsController.text.length;
      });
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentsController.dispose();
    super.dispose();
  }

  // --- (추가) 현재 로그인된 사용자의 이름을 가져오는 함수 ---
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
  // ----------------------------------------------------

  Future<void> _pickImages() async {
    if (_isUploading) return;
    try {
      final List<XFile> pickedFiles = await _picker.pickMultiImage();
      if (_images.length + pickedFiles.length > 5) {
        showToast("이미지는 최대 5장까지 첨부할 수 있습니다.");
        return;
      }
      setState(() {
        _images.addAll(pickedFiles);
      });
    } catch (e) {
      print("이미지 선택 오류: $e");
    }
  }

  // --- (수정) '글 올리기' 버튼 로직: 사용자 이름 사용 ---
  void _submitPost() async {
    if (_isUploading || _isUserDataLoading) return;
    if (_currentTitleLength == 0 && _currentContentsLength == 0) {
      showToast("제목과 내용을 입력해주세요.");
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      final now = DateTime.now();
      await FirebaseFirestore.instance.collection('free_posts').add({
        'postId': now.millisecondsSinceEpoch,
        'title': _titleController.text,
        'contents': _contentsController.text,
        'writer': _currentUserName ?? '익명', // '익명' 대신 가져온 사용자 이름 저장
        'date': DateFormat('MM/dd').format(now),
        'time': DateFormat('HH:mm').format(now),
        'commentCount': 0,
        'timestamp': FieldValue.serverTimestamp(),
      });

      showToast("게시글이 성공적으로 등록되었습니다.");

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      showToast("오류가 발생했습니다: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }
  // ----------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: white,
      appBar: AppBar(
        backgroundColor: white,
        surfaceTintColor: white,
        title: Text('글쓰기', style: mediumBlack18),
        leading: IconButton(
          icon: Icon(Icons.close, color: black, size: 24),
          onPressed: () {
            if (!_isUploading) {
              Navigator.pop(context);
            }
          },
        ),
        titleSpacing: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 이미지, 제목, 내용 UI는 이전과 동일
              Text("이미지", style: mediumBlack16),
              SizedBox(height: 10.h),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    InkWell(
                      onTap: _pickImages,
                      child: Container(
                        margin: EdgeInsets.only(right: 8.w),
                        width: 80.w,
                        height: 80.w,
                        decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8.r)),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt, color: Colors.grey[600]),
                            SizedBox(height: 4.h),
                            Text("${_images.length}/5", style: TextStyle(color: Colors.grey[600]))
                          ],
                        ),
                      ),
                    ),
                    ..._images.map((image) => buildImagePreview(image)).toList(),
                  ],
                ),
              ),
              SizedBox(height: 32.h),
              Text("제목", style: mediumBlack16),
              SizedBox(height: 10.h),
              Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomTextField(controller: _titleController, name: '제목을 입력하세요.', inputType: TextInputType.text, maxLines: 1, maxLength: 32),
                    SizedBox(height: 8.h),
                    Text('$_currentTitleLength/32', style: mediumGrey14)
                  ]),
              SizedBox(height: 32.h),
              Text("내용", style: mediumBlack16),
              SizedBox(height: 10.h),
              Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(height: 300.h, child: CustomTextField(controller: _contentsController, name: '내용을 입력하세요.', inputType: TextInputType.multiline, maxLines: 30, maxLength: 600)),
                    SizedBox(height: 8.h),
                    Text('$_currentContentsLength/600', style: mediumGrey14)
                  ])
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: AbsorbPointer(
          absorbing: _isUserDataLoading, // 사용자 정보 로딩 중 터치 방지
          child: Padding(
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h + MediaQuery.of(context).viewInsets.bottom),
            child: SizedBox(
              width: double.infinity,
              height: 45.h,
              child: ElevatedButton(
                onPressed: _submitPost,
                style: ElevatedButton.styleFrom(
                  backgroundColor: (_currentTitleLength == 0 && _currentContentsLength == 0) || _isUserDataLoading
                      ? black40
                      : black,
                  padding: EdgeInsets.symmetric(vertical: 6.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25.0)),
                  elevation: 2,
                ),
                child: _isUploading || _isUserDataLoading
                    ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 3)
                    : Text("글 올리기", style: mediumWhite16),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildImagePreview(XFile image) {
    return Padding(
      padding: EdgeInsets.only(right: 8.w),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 80.w,
            height: 80.w,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8.r),
              image: DecorationImage(image: FileImage(File(image.path)), fit: BoxFit.cover),
            ),
          ),
          Positioned(
            top: -5,
            right: -5,
            child: InkWell(
              onTap: () {
                if (_isUploading) return;
                setState(() {
                  _images.remove(image);
                });
              },
              child: Container(
                decoration: const BoxDecoration(color: Colors.black, shape: BoxShape.circle),
                child: Icon(Icons.close, color: Colors.white, size: 16.sp),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void showToast(String message) {
  Fluttertoast.showToast(
    msg: message,
    backgroundColor: Colors.grey.shade700,
    toastLength: Toast.LENGTH_SHORT,
    gravity: ToastGravity.BOTTOM,
    timeInSecForIosWeb: 1,
    textColor: Colors.white,
    fontSize: 14,
  );
}

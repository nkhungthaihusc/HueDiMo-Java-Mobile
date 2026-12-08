import 'package:flutter/material.dart';

class LegalInfoScreen extends StatelessWidget {
  const LegalInfoScreen({
    super.key,
    required this.title,
    required this.sections,
  });

  final String title;
  final List<({String heading, String body})> sections;

  factory LegalInfoScreen.terms() => const LegalInfoScreen(
        title: 'Điều khoản sử dụng',
        sections: [
          (
            heading: '1. Mục đích ứng dụng',
            body:
                'HueDiMo là nền tảng khám phá địa điểm du lịch, lên lịch trình và chia sẻ trải nghiệm tại Thành phố Huế.',
          ),
          (
            heading: '2. Nội dung đóng góp',
            body:
                'Người dùng chịu trách nhiệm về tính chính xác của địa điểm đóng góp, đánh giá và bình luận công khai.',
          ),
          (
            heading: '3. Quyền quản trị',
            body:
                'Quản trị viên có quyền phê duyệt địa điểm mới và khóa tài khoản vi phạm tiêu chuẩn cộng đồng.',
          ),
        ],
      );

  factory LegalInfoScreen.privacy() => const LegalInfoScreen(
        title: 'Quyền riêng tư',
        sections: [
          (
            heading: '1. Dữ liệu tài khoản',
            body:
                'Ứng dụng chỉ lưu tên, email, ảnh đại diện và lịch sử check-in/lịch trình của bạn trên máy chủ.',
          ),
          (
            heading: '2. Quyền vị trí & Ảnh',
            body:
                'Vị trí GPS chỉ được truy cập khi bạn bấm định vị, đóng góp địa điểm hoặc check-in. Ảnh chỉ được tải khi bạn chủ động chọn.',
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: sections.length,
          separatorBuilder: (_, _) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final item = sections[index];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.heading, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(item.body, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

const Color kPrimary = Color(0xFF1976D2);
const Color kBg = Color(0xFFF3F3F3);

class FieldLabel extends StatelessWidget {
  final String text;

  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
    );
  }
}

class StyledTextField extends StatelessWidget {
  final String hintText;
  final bool obscureText;
  final bool readOnly;
  final TextEditingController? controller;
  final void Function(String)? onChanged;

  const StyledTextField({
    super.key,
    this.controller,
    required this.hintText,
    this.obscureText = false,
    this.readOnly = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      obscureText: obscureText,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 21),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(fontSize: 21, color: Color(0xFF8B8B8B)),
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFFAFAFA),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFD2D2D2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFD2D2D2)),
        ),
      ),
    );
  }
}

class DropdownStub extends StatelessWidget {
  final String label;

  const DropdownStub({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD2D2D2)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 20))),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
        ],
      ),
    );
  }
}

class CircleIcon extends StatelessWidget {
  final IconData icon;
  final Color bgColor;
  final Color iconColor;

  const CircleIcon({
    super.key,
    required this.icon,
    required this.bgColor,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
      child: Icon(icon, color: iconColor, size: 30),
    );
  }
}

class DataCard extends StatelessWidget {
  final String id;
  final String area;
  final String members;
  final bool synced;
  final bool isDraft;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const DataCard({
    super.key,
    required this.id,
    required this.area,
    required this.members,
    required this.synced,
    this.isDraft = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    Color statusColor = const Color(0xFFF59E0B);
    String statusText = 'Pending';
    
    if (synced) {
      statusColor = const Color(0xFF4CAF50);
      statusText = 'Synced';
    } else if (isDraft) {
      statusColor = const Color(0xFF9E9E9E);
      statusText = 'Draft';
    }

    return Container(
      decoration: cardDecoration(),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(id, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(area, style: const TextStyle(color: Color(0xFF666666), fontSize: 22)),
          const SizedBox(height: 4),
          Text(members, style: const TextStyle(color: Color(0xFF666666), fontSize: 22)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: kPrimary),
                    foregroundColor: kPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    minimumSize: const Size.fromHeight(46),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  label: const Text('Edit', style: TextStyle(fontSize: 22)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDelete,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFF44336)),
                    foregroundColor: const Color(0xFFF44336),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    minimumSize: const Size.fromHeight(46),
                  ),
                  icon: const Icon(Icons.delete_outline, size: 20),
                  label: const Text('Delete', style: TextStyle(fontSize: 22)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor = const Color(0xFF1F1F1F),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: Color(0xFF666666), fontSize: 22))),
        Text(value, style: TextStyle(fontSize: 22, color: valueColor, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class IconInfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const IconInfoRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 20, color: const Color(0xFF666666)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Color(0xFF666666), fontSize: 14)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 18)),
            ],
          ),
        ),
      ],
    );
  }
}

class AddMemberButton extends StatelessWidget {
  const AddMemberButton({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {},
        icon: const Icon(Icons.person_add_alt_rounded),
        label: const Text('Add Member'),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: const Color(0xFFDCEAF8),
          foregroundColor: kPrimary,
          elevation: 0,
          textStyle: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

AppBar topBar(String title) {
  return AppBar(
    backgroundColor: kPrimary,
    foregroundColor: Colors.white,
    centerTitle: false,
    title: Text(title),
    actions: const [Padding(padding: EdgeInsets.only(right: 14), child: Icon(Icons.wifi))],
  );
}

Widget metricCard({
  required IconData icon,
  required Color iconBg,
  required Color iconColor,
  required String title,
  required String value,
}) {
  return Container(
    decoration: cardDecoration(),
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        CircleIcon(icon: icon, bgColor: iconBg, iconColor: iconColor),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Color(0xFF666666), fontSize: 20)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget primaryButton(String label, {required VoidCallback onTap, IconData? icon}) {
  return SizedBox(
    width: double.infinity,
    child: ElevatedButton.icon(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: icon != null ? Icon(icon) : const SizedBox.shrink(),
      label: Text(label, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
    ),
  );
}

Widget secondaryFilledButton(String label, {required VoidCallback onTap, IconData? icon}) {
  return SizedBox(
    width: double.infinity,
    child: ElevatedButton.icon(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: const Color(0xFFD8E9F9),
        foregroundColor: kPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: icon != null ? Icon(icon) : const SizedBox.shrink(),
      label: Text(label, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500)),
    ),
  );
}

Widget outlineButton(String label, {required VoidCallback onTap, IconData? icon}) {
  return SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        foregroundColor: kPrimary,
        side: const BorderSide(color: kPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: icon != null ? Icon(icon) : const SizedBox.shrink(),
      label: Text(label, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500)),
    ),
  );
}

BoxDecoration cardDecoration() {
  return BoxDecoration(
    color: const Color(0xFFF8F8F8),
    borderRadius: BorderRadius.circular(14),
    boxShadow: const [
      BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 2)),
    ],
  );
}

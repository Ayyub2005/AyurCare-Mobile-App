import 'package:flutter/material.dart';

class TextFormWidget extends StatelessWidget {
  final TextEditingController controller;
  final String hintName;
  final IconData icon;
  final bool isObscure;
  final TextInputType inputType;
  final String? Function(String?)? validator;

  const TextFormWidget({
    super.key,
    required this.controller,
    required this.hintName,
    required this.icon,
    required this.isObscure,
    this.inputType = TextInputType.text,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: isObscure,
      keyboardType: inputType,
      validator: validator,
      decoration: InputDecoration(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            width: 2,
            color: Colors.black,
          ),
        ),
        prefixIcon: Icon(icon),
        hintText: hintName,
        labelText: hintName,
        filled: true,
        fillColor: Colors.black26,
      ),
    );
  }
}

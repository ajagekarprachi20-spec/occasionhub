// import 'package:flutter/material.dart';
// import '../models/decoration_model.dart';
//
// class DecorationCard extends StatelessWidget {
//
//   final DecorationModel decoration;
//
//   const DecorationCard({super.key, required this.decoration});
//
//   @override
//   Widget build(BuildContext context) {
//
//     return Card(
//
//       child: ListTile(
//
//         leading: Image.network(
//           decoration.imageUrl,
//           width: 60,
//           fit: BoxFit.cover,
//         ),
//
//         title: Text(decoration.title),
//
//         subtitle: Text("₹ ${decoration.price}"),
//
//         onTap: () {
//           Navigator.pushNamed(
//             context,
//             '/decoration_details',
//             arguments: decoration,
//           );
//         },
//       ),
//     );
//   }
// }
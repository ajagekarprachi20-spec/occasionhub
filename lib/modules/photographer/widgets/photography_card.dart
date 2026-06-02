import 'package:flutter/material.dart';

class PhotographyCard extends StatelessWidget {
  final Map data;
  final VoidCallback onBook;

  PhotographyCard({required this.data, required this.onBook});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      margin: EdgeInsets.all(10),
      child: Column(
        children: [
          Image.network(data['image_url'], height: 180, fit: BoxFit.cover),
          ListTile(
            title: Text(data['title']),
            subtitle: Text("₹${data['price']}"),
            trailing: ElevatedButton(
              onPressed: onBook,
              child: Text("Book"),
            ),
          ),
        ],
      ),
    );
  }
}
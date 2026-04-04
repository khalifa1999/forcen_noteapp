import 'package:flutter/material.dart';

class ScreenTwo extends StatelessWidget {
  const ScreenTwo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.all(70),
            child: Image.asset("assets/images/cuate.png"),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              "Accéder à vos notes à tout instant de manière sécurisée",
              style: TextStyle(fontSize: 20),
            ),
          ),
        ],
      ),
    );
  }
}

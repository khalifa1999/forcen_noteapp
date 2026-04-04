import 'package:flutter/material.dart';

class ScreenThree extends StatelessWidget {
  const ScreenThree({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.all(70),
            child: Image.asset("assets/images/pana.png"),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              "Recevez des notifications en temps réel par rapport à vos différentes échéances",
              style: TextStyle(fontSize: 20),
            ),
          ),
        ],
      ),
    );
  }
}

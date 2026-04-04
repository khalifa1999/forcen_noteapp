import 'package:flutter/material.dart';

class ScreenOne extends StatelessWidget {
  const ScreenOne({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.all(70),
            child: Image.asset("assets/images/bro.png"),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: RichText(
              text: TextSpan(
                text: "Bienvenue sur \t",
                style: TextStyle(fontSize: 20),
                children: [
                  TextSpan(
                    text: "Force-N Note App. \n",
                    style: TextStyle(
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.red,
                      decorationStyle: TextDecorationStyle.wavy,
                    ),
                  ),
                  TextSpan(text: "Prenez vos notes et consultez les plus tard"),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

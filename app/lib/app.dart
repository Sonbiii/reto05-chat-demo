import 'package:flutter/material.dart';

import 'pantallas/pantalla_entrada.dart';

/// Colores de la app: pizarra (cabecera), tiza (mis mensajes) y papel de cuaderno.
abstract final class Colores {
  static const pizarra = Color(0xFF1F3B33);
  static const pizarraClara = Color(0xFF2C5145);
  static const tiza = Color(0xFFF4E07A);
  static const textoTiza = Color(0xFF3B3410);
  static const papel = Color(0xFFF2F5F3);
  static const cuadricula = Color(0xFFDFE7E2);
  static const conectado = Color(0xFF3FBF7F);
  static const conectando = Color(0xFFE8B13C);
  static const desconectado = Color(0xFF9AA7A1);
}

class UditChatApp extends StatelessWidget {
  const UditChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    final esquema = ColorScheme.fromSeed(
      seedColor: Colores.pizarra,
      primary: Colores.pizarra,
      secondary: Colores.tiza,
    );
    return MaterialApp(
      title: 'UDIT Chat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: esquema,
        scaffoldBackgroundColor: Colores.papel,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colores.pizarra,
          foregroundColor: Colors.white,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      home: const PantallaEntrada(),
    );
  }
}

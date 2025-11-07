// Arquivo de teste para os widgets do aplicativo.
// Testes de widget verificam se a UI se parece e se comporta como esperado.

import 'package:bill_splitter_app/main.dart';
import 'package:bill_splitter_app/services/auth_service.dart';
import 'package:bill_splitter_app/services/data_service.dart';
// Importa o novo serviço de tema
import 'package:bill_splitter_app/services/theme_service.dart'; 
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Define um novo teste de widget.
  testWidgets('App starts and shows Login Screen', (WidgetTester tester) async {
    // PREPARAÇÃO (Arrange):
    // Crie instâncias dos seus serviços.
    final authService = AuthService();
    final dataService = DataService();
    // Instancia o novo serviço de tema
    final themeService = ThemeService(); 

    // AÇÃO (Act):
    // Construa o widget principal do app (MyApp) e dispare um frame para renderizá-lo.
    // Agora passa todos os serviços necessários, incluindo o themeService.
    await tester.pumpWidget(MyApp(
      authService: authService,
      dataService: dataService,
      themeService: themeService, // Passa o serviço de tema
    ));

    // Aguarda todas as animações e operações assíncronas terminarem.
    await tester.pumpAndSettle();

    // VERIFICAÇÃO (Assert):
    // Verifica se a tela de login é exibida corretamente.
    expect(find.text('Login'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'E-mail'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Senha'), findsOneWidget);
  });
}
import 'package:bill_splitter_app/models/debt.dart';
import 'package:bill_splitter_app/models/user.dart' as app_user;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:math'; // Importa a biblioteca Math para gerar cores aleatórias

/// Tela que exibe os gráficos de análise (Pizza e Barras)
/// para uma dívida específica.
class AnalyticsScreen extends StatefulWidget {
  final Debt debt;
  final app_user.User currentUser;

  const AnalyticsScreen({
    super.key,
    required this.debt,
    required this.currentUser,
  });

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  // Opção de filtro selecionada (ex: 'Este Mês', 'Total')
  String _selectedFilter = 'Total';
  final List<String> _filterOptions = ['Total', 'Este Mês', 'Mês Passado'];

  // Mapas para armazenar os dados processados para os gráficos
  Map<String, double> _categoryTotals = {};
  Map<String, double> _monthlyTotals = {};

  // Mapa para armazenar as cores de cada categoria
  final Map<String, Color> _categoryColors = {};
  // Gerador de números aleatórios para as cores
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    // Gera as cores para as categorias assim que a tela é iniciada
    _generateCategoryColors();
    // Filtra os dados pela primeira vez (com o filtro 'Total')
    _filterData();
  }

  /// Gera uma cor aleatória e vibrante para uma categoria.
  Color _generateRandomColor() {
    // Gera uma cor com base no HSL (Hue, Saturation, Lightness)
    // Isso garante cores mais bonitas e vibrantes do que o RGB aleatório.
    return HSLColor.fromAHSL(
      1.0, // Alfa (opacidade)
      _random.nextDouble() * 360, // Hue (tonalidade, 0-360)
      0.5 + _random.nextDouble() * 0.4, // Saturation (saturação, 0.5-0.9)
      0.4 + _random.nextDouble() * 0.2, // Lightness (luminosidade, 0.4-0.6)
    ).toColor();
  }

  /// Associa cada categoria única a uma cor aleatória.
  void _generateCategoryColors() {
    for (var expense in widget.debt.expenses) {
      if (!_categoryColors.containsKey(expense.category)) {
        _categoryColors[expense.category] = _generateRandomColor();
      }
    }
  }

  /// Filtra as despesas com base na opção de filtro selecionada
  /// e recalcula os totais para os gráficos.
  void _filterData() {
    final now = DateTime.now();
    List<Expense> filteredExpenses;

    if (_selectedFilter == 'Este Mês') {
      filteredExpenses = widget.debt.expenses
          .where((e) => e.date.year == now.year && e.date.month == now.month)
          .toList();
    } else if (_selectedFilter == 'Mês Passado') {
      final lastMonth = DateTime(now.year, now.month - 1);
      filteredExpenses = widget.debt.expenses
          .where((e) => e.date.year == lastMonth.year && e.date.month == lastMonth.month)
          .toList();
    } else {
      // 'Total'
      filteredExpenses = widget.debt.expenses;
    }

    // Recalcula os totais de categoria
    _categoryTotals = {};
    for (var expense in filteredExpenses) {
      _categoryTotals.update(
        expense.category,
        (value) => value + expense.amount,
        // CORREÇÃO: O parâmetro para "se a chave não existir" é 'ifAbsent', não 'defaultValue'.
        ifAbsent: () => expense.amount,
      );
    }

    // Recalcula os totais mensais
    _monthlyTotals = {};
    for (var expense in filteredExpenses) {
      // Agrupa por 'Ano-Mês' para ordenar corretamente
      final monthKey = DateFormat('yyyy-MM').format(expense.date); 
      _monthlyTotals.update(
        monthKey,
        (value) => value + expense.amount,
        // CORREÇÃO: O parâmetro para "se a chave não existir" é 'ifAbsent', não 'defaultValue'.
        ifAbsent: () => expense.amount,
      );
    }

    // Atualiza a UI
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // **ATUALIZAÇÃO DE TEMA**: Obtém o tema atual (claro ou escuro)
    final theme = Theme.of(context);
    
    // **ATUALIZAÇÃO DE TEMA**: Define um estilo de texto padrão
    // para legendas e eixos, que funcionará em ambos os temas.
    final textStyle = theme.textTheme.bodyMedium;

    // Título principal da secção
    final titleStyle = theme.textTheme.titleLarge?.copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.bold,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Análise de Gastos'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Filtro de Período', style: titleStyle),
            DropdownButton<String>(
              value: _selectedFilter,
              isExpanded: true,
              items: _filterOptions.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (newValue) {
                if (newValue != null) {
                  setState(() {
                    _selectedFilter = newValue;
                    _filterData(); // Recalcula os dados ao mudar o filtro
                  });
                }
              },
            ),
            const SizedBox(height: 24),
            Text('Gastos por Categoria', style: titleStyle),
            const SizedBox(height: 16),
            // Constrói o gráfico de pizza, agora passando o estilo de texto
            SizedBox(
              height: 250,
              child: _buildPieChart(context, _getPieChartSections(textStyle)),
            ),
            const SizedBox(height: 16),
            // Constrói a legenda, agora passando o estilo de texto
            _buildLegend(theme, textStyle, _categoryTotals),

            const SizedBox(height: 32),
            Text('Gastos por Mês', style: titleStyle),
            const SizedBox(height: 16),
            // Constrói o gráfico de barras, agora passando o tema e o estilo
            SizedBox(
              height: 250,
              child: _buildBarChart(theme, textStyle, _monthlyTotals),
            ),
          ],
        ),
      ),
    );
  }

  /// Constrói o widget do Gráfico de Pizza
  Widget _buildPieChart(BuildContext context, List<PieChartSectionData> sections) {
    if (sections.isEmpty) {
      return const Center(child: Text('Sem dados para este período.'));
    }

    return PieChart(
      PieChartData(
        sectionsSpace: 4, // Espaço entre as fatias
        centerSpaceRadius: 60, // Raio do buraco no centro
        sections: sections, // As fatias
      ),
    );
  }

  /// Converte os dados de totais por categoria em "fatias" para o gráfico
  List<PieChartSectionData> _getPieChartSections(TextStyle? textStyle) {
    if (_categoryTotals.isEmpty) return [];

    final totalValue = _categoryTotals.values.reduce((a, b) => a + b);

    return _categoryTotals.entries.map((entry) {
      final percentage = (entry.value / totalValue) * 100;

      return PieChartSectionData(
        color: _categoryColors[entry.key], // Usa a cor gerada
        value: entry.value,
        title: '${percentage.toStringAsFixed(1)}%', // Mostra a percentagem
        radius: 60,
        // **ATUALIZAÇÃO DE TEMA**: Usa o estilo de texto do tema.
        // Adiciona uma cor branca com sombra para garantir a legibilidade
        // sobre cores de categoria escuras ou claras.
        titleStyle: textStyle?.copyWith(
          fontWeight: FontWeight.bold,
          color: Colors.white,
          shadows: [
            const Shadow(blurRadius: 2, color: Colors.black54)
          ]
        ),
        // Mostra o valor total e o nome da categoria no tooltip
        badgeWidget: Text(
          '${entry.key}\nR\$ ${entry.value.toStringAsFixed(2)}',
          textAlign: TextAlign.center,
          style: textStyle?.copyWith(fontSize: 10)
        ),
        badgePositionPercentageOffset: 1.2,
      );
    }).toList();
  }

  /// Constrói a legenda para o gráfico de pizza
  Widget _buildLegend(ThemeData theme, TextStyle? textStyle, Map<String, double> categoryTotals) {
    if (categoryTotals.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        // **ATUALIZAÇÃO DE TEMA**: Usa uma cor de fundo
        // subtil que se adapta ao tema.
        color: theme.colorScheme.surfaceContainerHighest,
      ),
      child: Column(
        children: categoryTotals.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  color: _categoryColors[entry.key], // Cor da categoria
                ),
                const SizedBox(width: 8),
                // **ATUALIZAÇÃO DE TEMA**: Usa o estilo de texto do tema
                Expanded(child: Text(entry.key, style: textStyle)),
                Text(
                  'R\$ ${entry.value.toStringAsFixed(2)}',
                  // **ATUALIZAÇÃO DE TEMA**: Usa o estilo de texto do tema
                  style: textStyle?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Constrói o widget do Gráfico de Barras
  Widget _buildBarChart(ThemeData theme, TextStyle? textStyle, Map<String, double> monthlyTotals) {
    if (monthlyTotals.isEmpty) {
      return const Center(child: Text('Sem dados para este período.'));
    }

    // Ordena as chaves (ex: '2023-10', '2023-11') para que o gráfico
    // apareça em ordem cronológica.
    final sortedKeys = monthlyTotals.keys.toList()..sort();
    
    // Converte as chaves 'yyyy-MM' para 'MMM/yy' (ex: 'Out/23')
    final labels = sortedKeys.map((key) {
      final date = DateFormat('yyyy-MM').parse(key);
      return DateFormat('MMM/yy', 'pt_BR').format(date);
    }).toList();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: monthlyTotals.values.reduce(max) * 1.2, // Define o eixo Y 20% acima do valor máximo
        titlesData: FlTitlesData(
          // Títulos do eixo X (Inferior)
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= labels.length) return const SizedBox.shrink();
                // **ATUALIZAÇÃO DE TEMA**: Usa o estilo de texto do tema
                return Text(labels[index], style: textStyle?.copyWith(fontSize: 10));
              },
            ),
          ),
          // Títulos do eixo Y (Esquerda)
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                if (value == 0 || value == meta.max) return const SizedBox.shrink(); // Omite o primeiro e último
                // **ATUALIZAÇÃO DE TEMA**: Usa o estilo de texto do tema
                return Text('R\$${value.toInt()}', style: textStyle?.copyWith(fontSize: 10));
              },
            ),
          ),
          // Desativa os títulos do topo e da direita
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        // Grelha e Borda
        borderData: FlBorderData(show: false), // Sem borda
        gridData: FlGridData(
          show: true,
          // **ATUALIZAÇÃO DE TEMA**: Desenha linhas de grelha horizontais
          // usando a cor de 'divisor' do tema.
          getDrawingHorizontalLine: (value) => FlLine(
            color: theme.dividerColor,
            strokeWidth: 1,
          ),
          drawVerticalLine: false, // Sem linhas verticais
        ),
        // Dados das Barras
        barGroups: sortedKeys.asMap().entries.map((entry) {
          final index = entry.key;
          final key = entry.value;
          final total = monthlyTotals[key]!;
          
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: total, // Altura da barra
                // **ATUALIZAÇÃO DE TEMA**: Cor principal da barra
                color: theme.colorScheme.primary, 
                width: 16,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                // Fundo "fantasma" da barra
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: monthlyTotals.values.reduce(max) * 1.2,
                  // **ATUALIZAÇÃO DE TEMA**: Cor de fundo da barra
                  color: theme.colorScheme.onSurface.withOpacity(0.1),
                )
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
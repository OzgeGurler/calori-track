import 'package:flutter/material.dart';

import '../../models/food_model.dart';
import '../../navigation/app_routes.dart';
import '../../services/api_exception.dart';
import '../../state/auth_controller.dart';

class AdminFoodsScreen extends StatefulWidget {
  final AuthController authController;
  final VoidCallback? onDataChanged;

  const AdminFoodsScreen({
    super.key,
    required this.authController,
    this.onDataChanged,
  });

  @override
  State<AdminFoodsScreen> createState() => AdminFoodsScreenState();
}

class AdminFoodsScreenState extends State<AdminFoodsScreen> {
  final _searchController = TextEditingController();
  bool? _verifiedFilter; // null: Tümü, false: Onay Bekleyen, true: Onaylı
  String? _sourceFilter;
  bool _loading = true;
  String? _error;
  List<FoodModel> _foods = const [];

  static const Map<String?, String> _sources = {
    null: 'Tüm Kaynaklar',
    'local': 'Yerel',
    'openfoodfacts': 'OpenFoodFacts',
    'usda': 'USDA',
    'fatsecret': 'FatSecret',
    'user_custom': 'Kullanıcı',
  };

  @override
  void initState() {
    super.initState();
    loadFoods();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void applyFilter({bool? verified}) {
    setState(() => _verifiedFilter = verified);
    loadFoods();
  }

  Future<void> openCreateFoodDialog() async {
    final nameCtrl = TextEditingController();
    final brandCtrl = TextEditingController();
    final servingGramsCtrl = TextEditingController(text: '100');
    final servingLabelCtrl = TextEditingController(text: '100g');
    final caloriesCtrl = TextEditingController();
    final proteinCtrl = TextEditingController(text: '0');
    final carbsCtrl = TextEditingController(text: '0');
    final fatCtrl = TextEditingController(text: '0');
    final imageUrlCtrl = TextEditingController();
    bool saving = false;
    String? dialogError;

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Kataloğa Yeni Besin Ekle'),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Besin Adı (Örn: Avokado 100g)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: brandCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Marka (Opsiyonel)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: servingGramsCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Porsiyon (g)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: servingLabelCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Etiket',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: caloriesCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Kalori (kcal)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: proteinCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Protein (g)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: carbsCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Karbonhidrat (g)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: fatCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Yağ (g)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: imageUrlCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Görsel URL (Opsiyonel)',
                        ),
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          dialogError!,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () {
                          FocusScope.of(dialogContext).unfocus();
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('İptal'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final name = nameCtrl.text.trim();
                          final servingGrams =
                              int.tryParse(servingGramsCtrl.text.trim());
                          final calories = double.tryParse(
                            caloriesCtrl.text.trim().replaceAll(',', '.'),
                          );
                          final protein = double.tryParse(
                            proteinCtrl.text.trim().replaceAll(',', '.'),
                          );
                          final carbs = double.tryParse(
                            carbsCtrl.text.trim().replaceAll(',', '.'),
                          );
                          final fat = double.tryParse(
                            fatCtrl.text.trim().replaceAll(',', '.'),
                          );

                          if (name.isEmpty ||
                              servingGrams == null ||
                              servingGrams <= 0 ||
                              calories == null ||
                              calories < 0 ||
                              protein == null ||
                              protein < 0 ||
                              carbs == null ||
                              carbs < 0 ||
                              fat == null ||
                              fat < 0) {
                            setDialogState(() {
                              dialogError =
                                  'Lütfen besin adı ve geçerli sayısal değerler girin.';
                            });
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                            dialogError = null;
                          });

                          try {
                            await widget.authController.api.createAdminFood(
                              FoodCreatePayload(
                                name: name,
                                brand: brandCtrl.text.trim(),
                                imageUrl: imageUrlCtrl.text.trim(),
                                servingGrams: servingGrams,
                                servingLabel: servingLabelCtrl.text.trim(),
                                calories: calories,
                                protein: protein,
                                carbs: carbs,
                                fat: fat,
                              ),
                            );
                            if (dialogContext.mounted) {
                              FocusScope.of(dialogContext).unfocus();
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                dialogError = e.message;
                                saving = false;
                              });
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Onaylı Ekle'),
                ),
              ],
            );
          },
        );
      },
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      nameCtrl.dispose();
      brandCtrl.dispose();
      servingGramsCtrl.dispose();
      servingLabelCtrl.dispose();
      caloriesCtrl.dispose();
      proteinCtrl.dispose();
      carbsCtrl.dispose();
      fatCtrl.dispose();
      imageUrlCtrl.dispose();
    });

    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Yeni besin onaylı olarak eklendi.')),
      );
      widget.onDataChanged?.call();
      await loadFoods();
    }
  }

  Future<void> loadFoods() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.authController.api.listAdminFoods(
        verified: _verifiedFilter,
        source: _sourceFilter,
        query: _searchController.text,
      );
      if (!mounted) return;
      setState(() => _foods = list);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isUnauthorized) {
        await widget.authController.logout();
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (_) => false,
        );
        return;
      }
      setState(() => _error = e.message);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _verifyFood(FoodModel food) async {
    try {
      await widget.authController.api.verifyAdminFood(food.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${food.name} onaylandı.')),
      );
      widget.onDataChanged?.call();
      await loadFoods();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _deleteFood(FoodModel food) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Besini Sil'),
        content: Text(
          '"${food.name}" besinini veritabanından kalıcı olarak silmek istediğinize emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.authController.api.deleteAdminFood(food.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${food.name} silindi.')),
      );
      widget.onDataChanged?.call();
      await loadFoods();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _openEditFoodDialog(FoodModel food) async {
    final nameCtrl = TextEditingController(text: food.name);
    final brandCtrl = TextEditingController(text: food.brand ?? '');
    final servingGramsCtrl =
        TextEditingController(text: food.servingGrams.toString());
    final servingLabelCtrl =
        TextEditingController(text: food.servingLabel ?? '100g');
    final caloriesCtrl = TextEditingController(text: food.calories.toString());
    final proteinCtrl = TextEditingController(text: food.protein.toString());
    final carbsCtrl = TextEditingController(text: food.carbs.toString());
    final fatCtrl = TextEditingController(text: food.fat.toString());
    final imageUrlCtrl = TextEditingController(text: food.imageUrl ?? '');
    bool isVerified = food.isVerified;
    bool saving = false;
    String? dialogError;

    final updated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Besini Düzenle'),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(labelText: 'Besin Adı'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: brandCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Marka (Opsiyonel)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: servingGramsCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Porsiyon (g)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: servingLabelCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Porsiyon Etiketi',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: caloriesCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration:
                                  const InputDecoration(labelText: 'Kalori'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: proteinCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration:
                                  const InputDecoration(labelText: 'Protein (g)'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: carbsCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Karbonhidrat (g)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: fatCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration:
                                  const InputDecoration(labelText: 'Yağ (g)'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: imageUrlCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Görsel URL (Opsiyonel)',
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Onaylı Besin'),
                        value: isVerified,
                        onChanged: (v) => setDialogState(() => isVerified = v),
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          dialogError!,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () {
                          FocusScope.of(dialogContext).unfocus();
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('İptal'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final name = nameCtrl.text.trim();
                          final servingGrams =
                              int.tryParse(servingGramsCtrl.text.trim());
                          final calories = double.tryParse(
                            caloriesCtrl.text.trim().replaceAll(',', '.'),
                          );
                          final protein = double.tryParse(
                            proteinCtrl.text.trim().replaceAll(',', '.'),
                          );
                          final carbs = double.tryParse(
                            carbsCtrl.text.trim().replaceAll(',', '.'),
                          );
                          final fat = double.tryParse(
                            fatCtrl.text.trim().replaceAll(',', '.'),
                          );

                          if (name.isEmpty ||
                              servingGrams == null ||
                              servingGrams <= 0 ||
                              calories == null ||
                              calories < 0 ||
                              protein == null ||
                              protein < 0 ||
                              carbs == null ||
                              carbs < 0 ||
                              fat == null ||
                              fat < 0) {
                            setDialogState(() {
                              dialogError =
                                  'Lütfen tüm sayısal değerleri geçerli girin.';
                            });
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                            dialogError = null;
                          });

                          try {
                            await widget.authController.api.updateAdminFood(
                              foodId: food.id,
                              payload: FoodUpdatePayload(
                                name: name,
                                brand: brandCtrl.text.trim(),
                                servingGrams: servingGrams,
                                servingLabel: servingLabelCtrl.text.trim(),
                                calories: calories,
                                protein: protein,
                                carbs: carbs,
                                fat: fat,
                                imageUrl: imageUrlCtrl.text.trim(),
                                isVerified: isVerified,
                              ),
                            );
                            if (dialogContext.mounted) {
                              FocusScope.of(dialogContext).unfocus();
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                dialogError = e.message;
                                saving = false;
                              });
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Kaydet'),
                ),
              ],
            );
          },
        );
      },
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      nameCtrl.dispose();
      brandCtrl.dispose();
      servingGramsCtrl.dispose();
      servingLabelCtrl.dispose();
      caloriesCtrl.dispose();
      proteinCtrl.dispose();
      carbsCtrl.dispose();
      fatCtrl.dispose();
      imageUrlCtrl.dispose();
    });

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Besin bilgileri güncellendi.')),
      );
      widget.onDataChanged?.call();
      await loadFoods();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Besin adına göre filtrele...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              loadFoods();
                            },
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => loadFoods(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: _loading ? null : loadFoods,
                child: const Text('Ara'),
              ),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: openCreateFoodDialog,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Ekle'),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Tümü'),
                selected: _verifiedFilter == null,
                onSelected: (_) => applyFilter(verified: null),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Onay Bekleyen'),
                selected: _verifiedFilter == false,
                onSelected: (_) => applyFilter(verified: false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Onaylı'),
                selected: _verifiedFilter == true,
                onSelected: (_) => applyFilter(verified: true),
              ),
              const SizedBox(width: 12),
              DropdownButton<String?>(
                value: _sourceFilter,
                underline: const SizedBox.shrink(),
                items: _sources.entries
                    .map(
                      (e) => DropdownMenuItem<String?>(
                        value: e.key,
                        child: Text(e.value, style: const TextStyle(fontSize: 13)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() => _sourceFilter = value);
                  loadFoods();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            FilledButton.tonal(
                              onPressed: loadFoods,
                              child: const Text('Tekrar Dene'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _foods.isEmpty
                      ? Center(
                          child: Text(
                            'Seçili filtrelere uygun besin bulunamadı.',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: loadFoods,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: _foods.length,
                            itemBuilder: (context, index) {
                              final food = _foods[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  food.name,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${food.calories.toStringAsFixed(0)} kcal '
                                                  '(${food.servingLabel ?? '${food.servingGrams}g'}) • '
                                                  'P:${food.protein}g K:${food.carbs}g Y:${food.fat}g',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey.shade700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: food.isVerified
                                                  ? Colors.green.shade100
                                                  : Colors.orange.shade100,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              food.isVerified
                                                  ? 'Onaylı'
                                                  : 'Bekliyor',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: food.isVerified
                                                    ? Colors.green.shade900
                                                    : Colors.orange.shade900,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Chip(
                                            visualDensity:
                                                VisualDensity.compact,
                                            label: Text(
                                              food.sourceLabel,
                                              style:
                                                  const TextStyle(fontSize: 11),
                                            ),
                                          ),
                                          if (food.brand != null &&
                                              food.brand!.isNotEmpty) ...[
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                food.brand!,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ] else
                                            const Spacer(),
                                          if (!food.isVerified)
                                            IconButton(
                                              tooltip: 'Tek tıkla onayla',
                                              icon: const Icon(
                                                Icons.check_circle_outline,
                                                color: Colors.green,
                                              ),
                                              onPressed: () =>
                                                  _verifyFood(food),
                                            ),
                                          IconButton(
                                            tooltip: 'Düzenle',
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              color: Colors.blueGrey,
                                            ),
                                            onPressed: () =>
                                                _openEditFoodDialog(food),
                                          ),
                                          IconButton(
                                            tooltip: 'Sil',
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              color: Colors.redAccent,
                                            ),
                                            onPressed: () => _deleteFood(food),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}
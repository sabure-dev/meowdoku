import 'dart:typed_data';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../core/pets/pet_skin.dart';
import '../settings/app_settings_controller.dart';

/// Modal editor to upload a custom pet photo and pick/upload its treat icon.
class CustomPetEditorSheet extends StatefulWidget {
  const CustomPetEditorSheet({
    super.key,
    required this.settings,
  });

  final AppSettingsController settings;

  static Future<void> show(
    BuildContext context,
    AppSettingsController settings,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: settings.activeTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CustomPetEditorSheet(settings: settings),
    );
  }

  @override
  State<CustomPetEditorSheet> createState() => _CustomPetEditorSheetState();
}

class _CustomPetEditorSheetState extends State<CustomPetEditorSheet> {
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _nameController;
  Uint8List? _petBytes;
  Uint8List? _lifeBytes;
  late TreatPreset _treatPreset;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.settings.customPetName,
    );
    _petBytes = widget.settings.customPetImageBytes;
    _lifeBytes = widget.settings.customLifeImageBytes;
    _treatPreset = widget.settings.customTreatPreset;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage({required bool isPet}) async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        if (isPet) {
          _petBytes = bytes;
        } else {
          _lifeBytes = bytes;
        }
        _statusMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Не удалось загрузить фото: $e';
      });
    }
  }

  Future<void> _save() async {
    final petBytes = _petBytes;
    if (petBytes == null) {
      setState(() {
        _statusMessage = 'Сначала выберите фото питомца.';
      });
      return;
    }
    await widget.settings.saveCustomPet(
      name: _nameController.text,
      headBytes: petBytes,
      treatPreset: _treatPreset,
      lifeBytes: _lifeBytes,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 22 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.ruleCellEmpty,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Свой питомец из фото',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: GestureDetector(
                onTap: () => _pickImage(isPet: true),
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFDE9537),
                      width: 2,
                    ),
                  ),
                  child: _petBytes != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Image.memory(_petBytes!, fit: BoxFit.cover),
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              Icons.add_a_photo_rounded,
                              color: AppColors.iconPrimary,
                              size: 30,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Фото',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.iconPrimary,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Имя питомца',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Лакомство (жизни)',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final preset in TreatPreset.values)
                  ChoiceChip(
                    avatar: SvgPicture.asset(
                      preset.activeAsset,
                      width: 18,
                      height: 18,
                    ),
                    label: Text(preset.label),
                    selected: _lifeBytes == null && _treatPreset == preset,
                    onSelected: (_) {
                      setState(() {
                        _treatPreset = preset;
                        _lifeBytes = null;
                      });
                    },
                  ),
                ActionChip(
                  avatar: _lifeBytes != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.memory(
                            _lifeBytes!,
                            width: 18,
                            height: 18,
                            fit: BoxFit.cover,
                          ),
                        )
                      : const Icon(Icons.add_photo_alternate_rounded, size: 18),
                  label: Text(
                    _lifeBytes != null ? 'Своё фото ✓' : 'Своё фото',
                  ),
                  onPressed: () => _pickImage(isPet: false),
                ),
              ],
            ),
            if (_statusMessage != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _statusMessage!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFDE9537),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _save,
                child: const Text(
                  'Сохранить питомца',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

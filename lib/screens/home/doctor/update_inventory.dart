import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/blood_inventory_provider.dart';

class UpdateInventory extends StatefulWidget {
  const UpdateInventory({super.key});

  @override
  State<UpdateInventory> createState() => _UpdateInventoryState();
}

class _UpdateInventoryState extends State<UpdateInventory> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {
    'A+': TextEditingController(),
    'A-': TextEditingController(),
    'B+': TextEditingController(),
    'B-': TextEditingController(),
    'AB+': TextEditingController(),
    'AB-': TextEditingController(),
    'O+': TextEditingController(),
    'O-': TextEditingController(),
  };
  bool _isLoading = false;

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _updateInventory() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final inventoryProvider = Provider.of<BloodInventoryProvider>(context, listen: false);
      final Map<String, int> inventory = {};

      for (var entry in _controllers.entries) {
        final bloodType = entry.key;
        final units = int.tryParse(entry.value.text.trim()) ?? 0;
        inventory[bloodType] = units;
      }

      await inventoryProvider.updateInventory(inventory);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Inventory updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Update Inventory'),
        backgroundColor: Colors.red[900],
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Blood Inventory',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Enter the number of units available for each blood type',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 24),
                      StreamBuilder<Map<String, int>>(
                        stream: Provider.of<BloodInventoryProvider>(context).getInventory(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }

                          if (snapshot.hasError) {
                            return Center(
                              child: Text('Error: ${snapshot.error}'),
                            );
                          }

                          final inventory = snapshot.data ?? {};
                          
                          // Initialize controllers with current values
                          for (var entry in inventory.entries) {
                            if (_controllers.containsKey(entry.key)) {
                              _controllers[entry.key]?.text = entry.value.toString();
                            }
                          }

                          return Column(
                            children: _controllers.entries.map((entry) {
                              final bloodType = entry.key;
                              final controller = entry.value;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: TextFormField(
                                  controller: controller,
                                  decoration: InputDecoration(
                                    labelText: 'Blood Type $bloodType',
                                    border: const OutlineInputBorder(),
                                    prefixIcon: const Icon(Icons.bloodtype),
                                    suffixText: 'units',
                                  ),
                                  keyboardType: TextInputType.number,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter number of units';
                                    }
                                    final number = int.tryParse(value);
                                    if (number == null || number < 0) {
                                      return 'Please enter a valid number';
                                    }
                                    return null;
                                  },
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _updateInventory,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[900],
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : const Text(
                          'Update Inventory',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
} 
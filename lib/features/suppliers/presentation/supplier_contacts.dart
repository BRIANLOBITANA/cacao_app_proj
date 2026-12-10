import 'package:material_ui/material_ui.dart';

import '../../../data/suppliers_repository.dart';
import '../../../models/supplier.dart';

class SupplierContacts extends StatelessWidget {
  const SupplierContacts(this.repository, {super.key});
  final SuppliersRepository repository;

  @override
  Widget build(BuildContext context) {
    void edit([Supplier? supplier]) {
      Navigator.push(context, MaterialPageRoute<void>(
        builder: (_) => _ContactForm(repository, supplier),
      ));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Supplier contacts')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => edit(),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Add supplier'),
      ),
      body: StreamBuilder<List<Supplier>>(
        stream: repository.suppliers.orderBy('name').snapshots().map(
          (snapshot) => snapshot.docs.map((doc) => doc.data()).toList(),
        ),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Could not load contacts.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final contacts = snapshot.requireData.where((s) => s.id != 'walkin').toList();
          if (contacts.isEmpty) return const Center(child: Text('Add your first supplier below.'));
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
            itemCount: contacts.length,
            itemBuilder: (context, index) {
              final supplier = contacts[index];
              return Card(child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const CircleAvatar(child: Icon(Icons.agriculture_outlined)),
                title: Text(supplier.name),
                subtitle: Text([
                  supplier.isRegular ? 'Regular supplier' : 'Non-regular supplier',
                  supplier.address ?? 'Address pending',
                  supplier.phone ?? 'Phone pending',
                ].join('\n')),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => edit(supplier),
              ));
            },
          );
        },
      ),
    );
  }
}

class _ContactForm extends StatefulWidget {
  const _ContactForm(this.repository, this.supplier);
  final SuppliersRepository repository;
  final Supplier? supplier;

  @override
  State<_ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<_ContactForm> {
  final form = GlobalKey<FormState>();
  late final reference = widget.repository.suppliers.doc(widget.supplier?.id);
  late bool regular = widget.supplier?.isRegular ?? false;
  String name = '';
  String address = '';
  String phone = '';
  bool saving = false;

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    form.currentState!.save();
    setState(() => saving = true);
    try {
      if (widget.supplier == null) {
        await reference.set(Supplier(id: reference.id, name: name,
          address: address, phone: phone, isRegular: regular));
      } else {
        await reference.update({'name': name, 'address': address,
          'phone': phone, 'isRegular': regular});
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save supplier. Please retry.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final supplier = widget.supplier;
    return Scaffold(
      appBar: AppBar(title: Text(supplier == null ? 'Add supplier' : 'Edit supplier')),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DropdownButtonFormField<bool>(
              initialValue: regular,
              decoration: const InputDecoration(labelText: 'Supplier type'),
              items: const [
                DropdownMenuItem(value: true, child: Text('Regular supplier')),
                DropdownMenuItem(value: false, child: Text('Non-regular supplier')),
              ],
              onChanged: saving ? null : (value) => setState(() => regular = value!),
            ),
            for (final (label, initial, icon, setter) in [
              ('Supplier name', supplier?.name, Icons.person_outline, (String v) { name = v; }),
              ('Address', supplier?.address, Icons.place_outlined, (String v) { address = v; }),
              ('Contact number', supplier?.phone, Icons.phone_outlined, (String v) { phone = v; }),
            ]) ...[
              const SizedBox(height: 18),
              TextFormField(
                initialValue: initial,
                enabled: !saving,
                keyboardType: label == 'Contact number' ? TextInputType.phone : TextInputType.text,
                decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
                validator: (value) => (value ?? '').trim().isEmpty ? 'Enter $label' : null,
                onSaved: (value) => setter(value!.trim()),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: saving ? null : save,
              child: Text(saving ? 'Saving…' : 'Save supplier')),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'cliente_form_screen.dart';
import '../../widgets/crud_list.dart';

class ClientesScreen extends StatelessWidget {
  const ClientesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CrudList(
      titulo: 'Clientes',
      ruta: '/clientes',
      claveLista: 'clientes',
      tituloItem: (c) => c['nombre']?.toString() ?? '',
      subtituloItem: (c) {
        final rnc = c['rnc']?.toString() ?? '';
        final tel = c['telefono']?.toString() ?? '';
        return [if (rnc.isNotEmpty) 'RNC: $rnc', if (tel.isNotEmpty) tel]
            .join(' · ');
      },
      formulario: (c) => ClienteFormScreen(cliente: c),
    );
  }
}

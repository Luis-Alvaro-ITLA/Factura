import 'package:flutter/material.dart';

import '../../widgets/crud_list.dart';
import 'producto_form_screen.dart';

class ProductosScreen extends StatelessWidget {
  const ProductosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CrudList(
      titulo: 'Productos',
      ruta: '/productos',
      claveLista: 'productos',
      tituloItem: (p) => p['nombre']?.toString() ?? '',
      subtituloItem: (p) {
        final precio = (p['precio'] as num?)?.toStringAsFixed(2) ?? '0.00';
        return 'RD\$ $precio · ITBIS ${p['tasa_itbis']}% · ${p['tipo'] ?? ''}';
      },
      formulario: (p) => ProductoFormScreen(producto: p),
    );
  }
}

import 'models/product_model.dart';

class MockData {
  static List<Product> generateMockProducts() {
    final List<String> categories = ['Electrónica', 'Ropa', 'Hogar', 'Deportes', 'Libros'];
    final List<Product> baseProducts = [
      Product(
        id: 'tech_1',
        name: 'Smartphone Pro Max',
        description: 'El teléfono inteligente definitivo con triple cámara de 108MP, pantalla AMOLED de 120Hz y batería de 5000mAh para todo el día.',
        price: 999.99,
        imageUrl: 'assets/images/smartphone.png',
        category: 'Electrónica',
        stock: 15,
        specifications: {
          'Pantalla': '6.7 pulgadas AMOLED',
          'Procesador': 'Octa-Core 3.2GHz',
          'RAM': '12GB LPDDR5',
          'Almacenamiento': '256GB UFS 3.1',
          'Cámara Trasera': '108MP + 12MP + 12MP',
          'Batería': '5000 mAh'
        },
      ),
      Product(
        id: 'tech_2',
        name: 'Auriculares Cancelación Ruido',
        description: 'Auriculares inalámbricos de diadema con cancelación activa de ruido híbrida, audio Hi-Res y hasta 40 horas de reproducción continua.',
        price: 249.99,
        imageUrl: 'assets/images/headphones.png',
        category: 'Electrónica',
        stock: 30,
        specifications: {
          'Autonomía': 'Hasta 40 horas',
          'Bluetooth': 'Versión 5.2',
          'Cancelación': 'Activa (ANC) Híbrida',
          'Puerto': 'USB-C de carga rápida',
          'Peso': '250 gramos'
        },
      ),
      Product(
        id: 'cloth_1',
        name: 'Chaqueta Impermeable Cortavientos',
        description: 'Chaqueta ligera diseñada para resistir climas fríos y lluviosos. Perfecta para caminatas al aire libre y uso diario en la ciudad.',
        price: 89.99,
        imageUrl: 'assets/images/jacket.png',
        category: 'Ropa',
        stock: 25,
        specifications: {
          'Material': '100% Poliéster reciclado',
          'Resistencia': 'Impermeable 10,000mm',
          'Cierre': 'Cremallera YKK sellada',
          'Bolsillos': '3 exteriores con cremallera'
        },
      ),
      Product(
        id: 'home_1',
        name: 'Cafetera Espresso Automática',
        description: 'Prepara café espresso, capuchino y latte de calidad profesional en casa con solo presionar un botón. Incluye espumador de leche de alta presión.',
        price: 189.99,
        imageUrl: 'assets/images/coffee_maker.png',
        category: 'Hogar',
        stock: 8,
        specifications: {
          'Presión': '15 Bares',
          'Capacidad': '1.5 Litros',
          'Potencia': '1350 W',
          'Materiales': 'Acero inoxidable'
        },
      ),
      Product(
        id: 'sport_1',
        name: 'Tapete de Yoga Ecológico',
        description: 'Tapete antideslizante fabricado con TPE ecológico biodegradable. Excelente amortiguación y soporte de 6mm de grosor para tus articulaciones.',
        price: 34.99,
        imageUrl: 'assets/images/yoga_mat.png',
        category: 'Deportes',
        stock: 50,
        specifications: {
          'Dimensiones': '183cm x 61cm x 0.6cm',
          'Material': 'TPE ecológico de doble capa',
          'Textura': 'Antideslizante en ambas caras',
          'Accesorios': 'Correa de transporte incluida'
        },
      ),
      Product(
        id: 'book_1',
        name: 'El Arte del Desarrollo en Dart',
        description: 'Guía exhaustiva para dominar la programación en Dart y Flutter. Aprende desde conceptos básicos hasta patrones avanzados y arquitectura de software.',
        price: 45.00,
        imageUrl: 'assets/images/book.png',
        category: 'Libros',
        stock: 12,
        specifications: {
          'Autor': 'Ana Gómez',
          'Páginas': '540 páginas',
          'Idioma': 'Español',
          'Formato': 'Tapa blanda'
        },
      )
    ];

    final List<Product> list = [];
    // Generamos 1000 productos a partir de los base
    for (int i = 1; i <= 1000; i++) {
      final base = baseProducts[(i - 1) % baseProducts.length];
      final category = categories[(i - 1) % categories.length];
      list.add(
        Product(
          id: '${base.id}_$i',
          name: '${base.name} #$i',
          description: base.description,
          price: base.price,
          imageUrl: base.imageUrl,
          category: category,
          stock: (i % 7 == 0) ? 0 : (10 + (i % 50)), // Algunos agotados para flujos alternos
          specifications: Map<String, String>.from(base.specifications)..['Modelo Ref'] = 'SKU-$i',
        ),
      );
    }
    return list;
  }
}

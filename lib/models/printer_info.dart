/// Printer Information Model
class PrinterInfo {
  final String name;
  final String type; // 'bluetooth', 'wifi', 'usb'
  final String? address;
  final Map<String, dynamic>? details;
  
  PrinterInfo({
    required this.name,
    required this.type,
    this.address,
    this.details,
  });
  
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'type': type,
      'address': address,
      ...?details,
    };
  }
}





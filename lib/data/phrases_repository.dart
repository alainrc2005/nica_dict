import 'models.dart';

/// Réplica de PhrasesRepository.kt (36 frases offline).
class PhrasesRepository {
  List<Phrase> all() => phrases;

  List<Phrase> byCategory(PhraseCategory category) =>
      phrases.where((p) => p.category == category).toList();
}

const phrases = <Phrase>[
  Phrase(id: 'cc1', category: PhraseCategory.callCenter, english: 'Thank you for calling. How can I help you today?', spanish: 'Gracias por llamar. ¿Cómo puedo ayudarle hoy?'),
  Phrase(id: 'cc2', category: PhraseCategory.callCenter, english: 'Can I have your full name, please?', spanish: '¿Me puede dar su nombre completo, por favor?'),
  Phrase(id: 'cc3', category: PhraseCategory.callCenter, english: 'Please hold for a moment while I check that.', spanish: 'Por favor espere un momento mientras lo verifico.'),
  Phrase(id: 'cc4', category: PhraseCategory.callCenter, english: 'I understand your concern.', spanish: 'Entiendo su preocupación.'),
  Phrase(id: 'cc5', category: PhraseCategory.callCenter, english: 'I will escalate this issue to my supervisor.', spanish: 'Voy a escalar este problema a mi supervisor.'),
  Phrase(id: 'cc6', category: PhraseCategory.callCenter, english: 'Let me confirm the details with you.', spanish: 'Permítame confirmar los detalles con usted.'),
  Phrase(id: 'cc7', category: PhraseCategory.callCenter, english: 'The issue has been resolved.', spanish: 'El problema ha sido resuelto.'),

  Phrase(id: 'iv1', category: PhraseCategory.interviews, english: 'Tell me about yourself.', spanish: 'Háblame de ti.'),
  Phrase(id: 'iv2', category: PhraseCategory.interviews, english: 'I am a hardworking and responsible person.', spanish: 'Soy una persona trabajadora y responsable.'),
  Phrase(id: 'iv3', category: PhraseCategory.interviews, english: 'What are your strengths and weaknesses?', spanish: '¿Cuáles son tus fortalezas y debilidades?'),
  Phrase(id: 'iv4', category: PhraseCategory.interviews, english: 'I have experience in customer service.', spanish: 'Tengo experiencia en atención al cliente.'),
  Phrase(id: 'iv5', category: PhraseCategory.interviews, english: 'Why do you want to work here?', spanish: '¿Por qué quieres trabajar aquí?'),
  Phrase(id: 'iv6', category: PhraseCategory.interviews, english: 'I am available to work full-time.', spanish: 'Estoy disponible para trabajar tiempo completo.'),

  Phrase(id: 'cs1', category: PhraseCategory.customerService, english: 'I apologize for the inconvenience.', spanish: 'Disculpe las molestias.'),
  Phrase(id: 'cs2', category: PhraseCategory.customerService, english: 'Could you please describe the problem?', spanish: '¿Podría describir el problema, por favor?'),
  Phrase(id: 'cs3', category: PhraseCategory.customerService, english: 'I will be happy to assist you.', spanish: 'Con gusto le ayudaré.'),
  Phrase(id: 'cs4', category: PhraseCategory.customerService, english: 'Your order is on the way.', spanish: 'Su pedido va en camino.'),
  Phrase(id: 'cs5', category: PhraseCategory.customerService, english: 'Would you like a refund or a replacement?', spanish: '¿Desea un reembolso o un reemplazo?'),

  Phrase(id: 'tr1', category: PhraseCategory.travel, english: 'Where is the bus stop?', spanish: '¿Dónde está la parada de autobús?'),
  Phrase(id: 'tr2', category: PhraseCategory.travel, english: 'I need a taxi, please.', spanish: 'Necesito un taxi, por favor.'),
  Phrase(id: 'tr3', category: PhraseCategory.travel, english: 'How much does it cost?', spanish: '¿Cuánto cuesta?'),
  Phrase(id: 'tr4', category: PhraseCategory.travel, english: 'I have a reservation.', spanish: 'Tengo una reservación.'),
  Phrase(id: 'tr5', category: PhraseCategory.travel, english: 'Where is the bathroom?', spanish: '¿Dónde está el baño?'),

  Phrase(id: 'pv1', category: PhraseCategory.phrasalVerbs, english: 'Pick up', spanish: 'Recoger / contestar (una llamada)', note: 'Pick up the phone. | Contesta el teléfono.'),
  Phrase(id: 'pv2', category: PhraseCategory.phrasalVerbs, english: 'Fill out', spanish: 'Llenar (un formulario)', note: 'Please fill out this form. | Por favor llena este formulario.'),
  Phrase(id: 'pv3', category: PhraseCategory.phrasalVerbs, english: 'Follow up', spanish: 'Dar seguimiento', note: 'I will follow up tomorrow. | Daré seguimiento mañana.'),
  Phrase(id: 'pv4', category: PhraseCategory.phrasalVerbs, english: 'Turn on / Turn off', spanish: 'Encender / Apagar', note: 'Turn off the computer. | Apaga la computadora.'),
  Phrase(id: 'pv5', category: PhraseCategory.phrasalVerbs, english: 'Look up', spanish: 'Buscar (información)', note: 'Look up the word in the dictionary. | Busca la palabra en el diccionario.'),

  Phrase(id: 'dy1', category: PhraseCategory.daily, english: 'How are you?', spanish: '¿Cómo estás?'),
  Phrase(id: 'dy2', category: PhraseCategory.daily, english: 'Nice to meet you.', spanish: 'Mucho gusto.'),
  Phrase(id: 'dy3', category: PhraseCategory.daily, english: "I don't understand.", spanish: 'No entiendo.'),
  Phrase(id: 'dy4', category: PhraseCategory.daily, english: 'Can you repeat that, please?', spanish: '¿Puede repetir eso, por favor?'),
  Phrase(id: 'dy5', category: PhraseCategory.daily, english: 'What does this mean?', spanish: '¿Qué significa esto?'),
  Phrase(id: 'dy6', category: PhraseCategory.daily, english: 'See you later.', spanish: 'Hasta luego.'),
];

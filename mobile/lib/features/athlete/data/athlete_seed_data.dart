import '../domain/athlete_models.dart';

/// Contenido estático oficial de VoleyFit Pro para Vóley, Nutrición, Hábitos y Glosario.
class AthleteSeedData {
  static const List<PrematchPhase> prematchPhases = [
    PrematchPhase(
      title: '🏃 Fase 1: Desplazamientos Dinámicos',
      duration: '0 a 3 min',
      subtitle: 'Aumenta la temperatura de músculos y tendones sin balón:',
      steps: [
        'Trote de fondo a red y regreso: Ida trotando de frente, regreso de espaldas (2 pasadas).',
        'Desplazamientos laterales defensivos: En posición baja con rodillas dobladas a 60°, tocando las líneas laterales sin cruzar los pies.',
        'Skipping bajo y talones a glúteos: 2 pasadas a ritmo progresivo.',
        'Paso Carioca (Cruce de cadera): Abre y rota la pelvis hacia adelante y atrás para soltar la cadera de saltador.',
      ],
      videoUrl:
          'https://www.youtube.com/results?search_query=calentamiento+dinamico+voleibol+desplazamientos',
    ),
    PrematchPhase(
      title: '🔄 Fase 2: Movilidad Articular Específica',
      duration: '3 a 6 min',
      steps: [
        'Círculos de brazos amplios: 15 círculos adelante y 15 atrás mientras caminas.',
        'Dislocaciones de hombro con toalla/casaca: Agarra tu casaca por los extremos y pásala sobre la cabeza con brazos rectos (10 reps).',
        'Zancadas con rotación torácica: Paso largo al frente y gira el torso hacia la pierna adelantada (5 reps por lado).',
        'Apoyo y pivote de metatarsos de tobillo: Círculos apoyando la punta para lubricar la cápsula articular.',
      ],
      videoUrl:
          'https://www.youtube.com/results?search_query=movilidad+articular+hombros+cadera+voleibol',
    ),
    PrematchPhase(
      title: '⚡ Fase 3: Pliometría Suave y Aterrizaje Silencioso',
      duration: '6 a 9 min',
      steps: [
        'Saltos de bloqueo submáximos (60-70%): Salta frente a la red simulada y aterriza en silencio absoluto con metatarsos doblando rodillas y caderas (6 saltos).',
        'Aproximación de remate (Approach de 3 pasos): Carrera izquierda-derecha-izquierda saltando al 75% sin balón (4 reps).',
        'Wall Sit o sentadilla isométrica rápida: 20 segundos para analgesia del tendón rotuliano.',
      ],
      videoUrl:
          'https://www.youtube.com/results?search_query=mecanica+aterrizaje+voleibol+prevenir+lesion',
    ),
    PrematchPhase(
      title: '🏐 Fase 4: Entrada en Calor con Balón Progresiva',
      duration: '9 a 12 min',
      steps: [
        'Voleo de dedos y antebrazo en pareja: Pases continuos buscando altura y control de piernas (2 min).',
        'Remates parados contra el piso: Golpea el balón a 2 metros flexionando la muñeca (calienta el manguito rotador).',
        'Remate en red progresivo: Inicia suave al 60% hacia zona media y en los últimos 3 balones acelera al 100%.',
      ],
      videoUrl:
          'https://www.youtube.com/results?search_query=calentamiento+con+balon+parejas+voleibol',
    ),
  ];

  static const List<GuideItem> injuryRules = [
    GuideItem(
      title: '⚠️ Jamás aterrices con piernas rígidas',
      subtitle: 'Tendón Rotuliano',
      content:
          'El tendón rotuliano soporta hasta 6 veces tu peso corporal. Si caes con la rodilla estirada, todo el impacto va al tendón y meniscos. Dobla rodillas y echa glúteos atrás como resorte.',
    ),
    GuideItem(
      title: '⚠️ No invadas la línea central al caer',
      subtitle: 'Prevención de Esguinces',
      content:
          'El 85% de esguinces de tobillo en vóley ocurren al pisar el pie del rival o compañero bajo la red. Entrena tu frenado vertical sin saltar hacia adelante.',
    ),
    GuideItem(
      title: '⚠️ Rotación y acompañamiento del remate',
      subtitle: 'Hombro del Rematador',
      content:
          'Al golpear el balón en el aire, deja que el brazo continúe su trayectoria diagonal hacia la cadera contraria. No frenes el brazo bruscamente en seco.',
    ),
  ];

  static const List<Map<String, String>> surplusChecklistItems = [
    {'key': 'm1', 'label': 'Desayuno 3 huevos + avena'},
    {'key': 'm2', 'label': 'Snack AM (Pan palta/queso)'},
    {'key': 'm3', 'label': 'Almuerzo + huevo/atún extra'},
    {'key': 'm4', 'label': 'Pre-entreno + Aceite/Maní +kcal'},
    {'key': 'm5', 'label': 'Cena reparadora post-gym'},
    {'key': 'w2', 'label': '2.5 L Agua + 7.5h Sueño'},
  ];

  static const List<NutritionMeal> studentMeals = [
    NutritionMeal(
      title: '🍳 Comida 1: Desayuno Energético en Casa (6:15 - 6:40 AM)',
      badge: '~720 kcal · 33g Prot',
      items: [
        '80g avena en hojuelas cocida con leche entera o agua.',
        '3 huevos enteros sancochados o revueltos con pizca de sal.',
        '1 plátano de seda grande en rodajas + 2 cdas de maní tostado molido.',
      ],
      note: 'Energía máxima para las primeras 4 horas de clase.',
    ),
    NutritionMeal(
      title: '🥪 Comida 2: Snack Frío Portátil #1 en Mochila (10:45 AM)',
      badge: '~460 kcal · 17g Prot',
      items: [
        '2 panes franceses rellenos con media palta y 40-50g de queso fresco serrano.',
        '1 puñado de maní tostado (30g) o 1 manzana / 2 mandarinas.',
      ],
      note: '100% frío y portátil: listo para comer en 5 minutos entre clases.',
    ),
    NutritionMeal(
      title: '🍲 Comida 3: Almuerzo en Comedor UNSAAC (1:30 - 2:00 PM)',
      badge: '~850 kcal · 38g Prot',
      items: [
        'Segundo completo del comedor (todo el arroz, papa o fideos para reponer glucógeno).',
        'Presa de pollo, carne o menestras completa.',
        'Truco Pro: Lleva 1 huevo duro o 1 lata chica de atún para asegurar los 38-40g de proteína.',
      ],
      note: 'Aporta el pico principal de carbohidratos y proteínas del día.',
    ),
    NutritionMeal(
      title: '🍌 Comida 4: Snack Frío Pre-Entreno (5:30 - 6:30 PM)',
      badge: '~420 kcal · 14g Prot',
      items: [
        'Opción Shaker: 50g avena molida + 1 cda de maní molido agitados con 250ml agua + 1 plátano.',
        'Opción Quiosco: 1 botellita de yogur (300-400ml) + 1 plátano seda.',
      ],
      note: 'Consumir 45 a 60 minutos antes de entrar a Intensity Gym.',
    ),
    NutritionMeal(
      title: '🐟 Comida 5: Cena Reparadora en Casa (9:15 - 9:45 PM)',
      badge: '~680 kcal · 32g Prot',
      items: [
        '1 lata de atún en agua/aceite (o 2 huevos cocidos / pollo desmenuzado).',
        '2 papas amarillas medianas sancochadas.',
        'Ensalada simple de tomate con limón y aceite de oliva + 1 vaso de agua.',
      ],
      note: 'Ligera de digerir para optimizar el sueño profundo y recuperación.',
    ),
  ];

  static const List<String> weeklyMarketBasket = [
    '1 cartón de huevos (30 u) · S/ 16.50',
    '1 kg pechuga de pollo o filete de res · S/ 14.50',
    '1/2 kg hígado de res · S/ 5.00 (Hierro para la altura de Cusco)',
    '3 latas de atún en conserva · S/ 12.00',
    '1 kg avena entera a granel · S/ 5.50',
    '1 mano de plátanos seda (10-12 u) · S/ 4.00',
    '2.5 kg arroz superior · S/ 10.00',
    '2 kg papa amarilla o camote · S/ 6.00',
    '1/2 kg lentejas serranas · S/ 4.50',
    '3 paltas maduras de valle · S/ 6.00',
    '1/4 kg maní tostado sin sal · S/ 3.50',
  ];

  static const List<GuideItem> glossaryTerms = [
    GuideItem(
      title: 'RIR (Repeticiones en Recámara)',
      subtitle: 'Control de Esfuerzo',
      content:
          'Cantidad de repeticiones limpias que aún podrías hacer antes del fallo muscular. RIR 1-2 es la zona ideal para hipertrofia sin quemar el sistema nervioso para vóley.',
    ),
    GuideItem(
      title: 'RPE (Esfuerzo Percibido)',
      subtitle: 'Escala 1 al 10',
      content:
          'RPE 8 equivale a RIR 2 (sentir que podías hacer 2 más). Permite autorregular el peso los días que duermes menos o estás cansado tras exámenes.',
    ),
    GuideItem(
      title: 'Tempo 3-1-1',
      subtitle: 'Tensión Mecánica',
      content:
          '3 segundos bajando el peso (fase excéntrica), 1 segundo de pausa abajo sin rebotar, y 1 segundo subiendo explosivo pero controlado.',
    ),
    GuideItem(
      title: 'PAP (Potenciación Post-Activación)',
      subtitle: 'Salto Vertical',
      content:
          'Realizar series pesadas o saltos reactivos horas antes del partido para despertar las fibras rápidas Tipo II y saltar más alto en cancha.',
    ),
    GuideItem(
      title: 'Doble Progresión',
      subtitle: 'Regla de Oro para Subir Pesos',
      content:
          'Elige un rango (ej. 8 a 12 reps). Mantén el mismo peso hasta lograr 12 reps limpias en todas tus series; en la siguiente sesión sube +1 a 2 kg en mancuernas o +2.5 a 5 kg en máquina.',
    ),
  ];
}

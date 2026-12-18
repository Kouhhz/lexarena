begin;

insert into public.questions (id, subject, prompt) overriding system value values
  (501001, 'Constitucional', 'Según la Constitución Política del Estado, ¿qué modelo de Estado adopta Bolivia? (Art. 1)'),
  (501002, 'Constitucional', '¿Dónde reside la soberanía del Estado boliviano? (Art. 7)'),
  (501003, 'Penal', '¿Qué protege la presunción de inocencia durante un proceso penal? (Art. 116.I)'),
  (501004, 'Constitucional', '¿Qué garantiza el derecho al debido proceso? (Art. 115.II)'),
  (501005, 'Constitucional', '¿Qué establece la Constitución sobre los idiomas oficiales? (Art. 5)')
on conflict (id) do nothing;

insert into public.question_options (id, question_id, option_order, option_text, is_correct) overriding system value values
  (502001, 501001, 1, 'Un Estado Unitario Social de Derecho Plurinacional Comunitario.', true),
  (502002, 501001, 2, 'Una monarquía parlamentaria.', false),
  (502003, 501001, 3, 'Una federación formada por países independientes.', false),
  (502004, 501001, 4, 'Un Estado sin autonomías ni pluralidad cultural.', false),
  (502005, 501002, 1, 'En el pueblo boliviano.', true),
  (502006, 501002, 2, 'Únicamente en la Asamblea Legislativa.', false),
  (502007, 501002, 3, 'En los gobiernos municipales.', false),
  (502008, 501002, 4, 'En las Fuerzas Armadas.', false),
  (502009, 501003, 1, 'Que la persona debe ser tratada como inocente mientras no se establezca legalmente su responsabilidad.', true),
  (502010, 501003, 2, 'Que toda denuncia demuestra por sí sola la culpabilidad.', false),
  (502011, 501003, 3, 'Que la persona investigada debe probar su inocencia.', false),
  (502012, 501003, 4, 'Que la Fiscalía no puede investigar delitos.', false),
  (502013, 501004, 1, 'Poder conocer lo que se le atribuye y ejercer su defensa dentro del proceso.', true),
  (502014, 501004, 2, 'Recibir una decisión sin conocer los motivos.', false),
  (502015, 501004, 3, 'Ser sancionada antes de presentar sus descargos.', false),
  (502016, 501004, 4, 'Evitar cualquier revisión judicial.', false),
  (502017, 501005, 1, 'El castellano y los idiomas de las naciones y pueblos indígena originario campesinos.', true),
  (502018, 501005, 2, 'Solo el castellano.', false),
  (502019, 501005, 3, 'Únicamente el castellano y el inglés.', false),
  (502020, 501005, 4, 'Cada departamento debe usar exclusivamente un idioma distinto.', false)
on conflict (id) do nothing;

insert into public.glossary_terms (
  id, term, subject, formal_definition, simple_definition, bolivian_example, lexito_explanation
) overriding system value values
  (
    503001, 'Presunción de inocencia', 'Penal',
    'Garantía por la que toda persona debe ser tratada como inocente mientras su responsabilidad no sea establecida conforme a ley. Constitución Política del Estado, art. 116.I.',
    'No se puede dar por culpable a alguien solo porque fue denunciado.',
    'Una denuncia por un hecho ocurrido en La Paz inicia una investigación, pero no reemplaza las pruebas necesarias para establecer quién lo cometió.',
    'La Fiscalía debe sostener la acusación con pruebas; la persona investigada puede conocerlas y defenderse.'
  ),
  (
    503002, 'Debido proceso', 'Constitucional',
    'Conjunto de garantías que protegen a las personas durante un procedimiento y permiten ejercer la defensa. Constitución Política del Estado, art. 115.II.',
    'Es que el procedimiento sea justo y te permita responder antes de una decisión.',
    'Antes de imponer una sanción municipal, la autoridad comunica los cargos y permite que la persona presente sus descargos.',
    'Una decisión justa requiere reglas claras, oportunidad de defenderse y una resolución conforme a ley.'
  ),
  (
    503003, 'Soberanía popular', 'Constitucional',
    'Principio por el que la soberanía reside en el pueblo boliviano y de él emanan las funciones públicas. Constitución Política del Estado, art. 7.',
    'El poder público nace del pueblo.',
    'La ciudadanía participa en elecciones para elegir a sus autoridades.',
    'Las autoridades ejercen atribuciones que provienen del pueblo y están sujetas a la Constitución y las leyes.'
  ),
  (
    503004, 'Pluralismo jurídico', 'Constitucional',
    'Reconocimiento constitucional de la coexistencia de distintas formas de jurisdicción dentro del Estado, conforme a la Constitución y la ley.',
    'En Bolivia existen distintas jurisdicciones reconocidas por la Constitución.',
    'La Constitución reconoce la jurisdicción indígena originaria campesina junto con la jurisdicción ordinaria, dentro de sus competencias.',
    'La pluralidad jurídica reconoce diferentes jurisdicciones; ninguna puede desconocer los derechos y garantías constitucionales.'
  )
on conflict (id) do nothing;

insert into public.glossary_keywords (id, term_id, keyword) overriding system value values
  (504001, 503001, 'presunción de inocencia'),
  (504002, 503001, 'inocencia'),
  (504003, 503002, 'debido proceso'),
  (504004, 503002, 'derecho a la defensa'),
  (504005, 503003, 'soberanía popular'),
  (504006, 503003, 'pueblo boliviano'),
  (504007, 503004, 'pluralismo jurídico'),
  (504008, 503004, 'jurisdicción indígena')
on conflict (id) do nothing;

insert into public.legal_cases (id, scenario) overriding system value values
  (
    505001,
    'En Cochabamba, una persona es denunciada por dañar un vehículo. La única prueba presentada hasta el momento es una foto nocturna borrosa que no permite identificar a nadie. La persona niega haber estado allí. ¿Qué argumentos respetan la presunción de inocencia y el derecho a la defensa?'
  )
on conflict (id) do nothing;

insert into public.case_arguments (id, case_id, role, argument_text, is_correct) overriding system value values
  (
    506001, 505001, 'D',
    'La foto no identifica a la persona y, sin otros elementos que la vinculen con el hecho, no basta por sí sola para establecer su responsabilidad.',
    true
  ),
  (
    506002, 505001, 'D',
    'La denuncia debe archivarse automáticamente porque una fotografía nunca puede ser valorada como prueba.',
    false
  ),
  (
    506003, 505001, 'F',
    'La Fiscalía debe verificar el origen y la fecha de la imagen, reunir otros elementos y permitir que la defensa los contradiga.',
    true
  ),
  (
    506004, 505001, 'F',
    'Se debe pedir condena porque la persona denunciada tiene que demostrar que es inocente.',
    false
  )
on conflict (id) do nothing;

commit;

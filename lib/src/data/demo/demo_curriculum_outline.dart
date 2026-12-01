/// DEMO ONLY: curriculum outline for lib/main_progress_demo.dart.
///
/// This fixture is temporary demonstration data and is never used by tests.
/// It will be replaced when real curriculum loading is wired.
library;

import 'package:pontis/src/model/progress/curriculum_outline.dart';

/// Demonstration [CurriculumOutline] covering Spanish and French sample units.
const CurriculumOutline demoCurriculumOutline = CurriculumOutline(
  modules: <OutlineModule>[
    OutlineModule(
      id: 'm-es-1',
      languageCode: 'es',
      title: 'Spanish 1',
      testId: 't-es-1',
      lessons: <OutlineLesson>[
        OutlineLesson(
          id: 'l-es-1',
          classes: <OutlineClass>[
            OutlineClass(
              id: 'c-es-1',
              classType: 'flashcard',
              /// Matches the 3-card demo deck in the composition root.
              itemCount: 3,
            ),
            OutlineClass(
              id: 'c-es-2',
              classType: 'fillInBlank',
              itemCount: 5,
            ),
          ],
        ),
        OutlineLesson(
          id: 'l-es-2',
          classes: <OutlineClass>[
            OutlineClass(
              id: 'c-es-3',
              classType: 'pronunciation',
              itemCount: 4,
            ),
          ],
        ),
      ],
    ),
    OutlineModule(
      id: 'm-fr-1',
      languageCode: 'fr',
      title: 'French 1',
      testId: 't-fr-1',
      lessons: <OutlineLesson>[
        OutlineLesson(
          id: 'l-fr-1',
          classes: <OutlineClass>[
            OutlineClass(
              id: 'c-fr-1',
              classType: 'flashcard',
              itemCount: 8,
            ),
          ],
        ),
      ],
    ),
  ],
);

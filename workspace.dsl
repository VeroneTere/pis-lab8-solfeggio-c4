workspace "Solfeggio Learning System" "Модель C4 автоматизованої системи управління навчанням сольфеджіо з генерацією вправ та акустичним аналізом (ЛР № 8)" {



    !impliedRelationships false



    model {

        // Особи - основні актори ЛР № 6

        student = person "Учень" "Проходить вступне тестування, виконує мелодичні вправи та вправи з інтервалів і акордів, переглядає динаміку прогресу"

        methodist = person "Методист" "Контролює прогрес закріпленої навчальної групи та переглядає зведену статистику успішності"



        // Зовнішні системи - ЛР № 1, ЛР № 3, ЛР № 6, ЛР № 7

        oauth = softwareSystem "OAuth-провайдер (Google)" "Підтверджує особу користувача без створення окремого пароля" "External"

        cloudStorage = softwareSystem "Хмарне сховище даних" "Зберігає аудіозаписи співу учнів в об'єктному сховищі (сховище D5)" "External"



        // Розроблювана програмна система

        solfeggio = softwareSystem "Система навчання сольфеджіо" "Автоматизована генерація вправ, відтворення еталона, акустичний аналіз співу, адаптація складності та групова аналітика" {

            clientApp = container "Клієнтський застосунок" "Інтерфейс учня й методиста, синтезатор еталона (M6), запис із мікрофона та первинне виділення висоти тону й позицій нот" "TypeScript, React (PWA / Capacitor), Web Audio API" "Browser"



            api = container "Solfeggio API" "Логіка прецедентів UC-01–UC-09: автентифікація, генерація вправ, акустична оцінка й класифікація помилок, адаптація складності та звітність" "Python, FastAPI (модульний моноліт)" {

                group "Шар представлення" {

                    authFilter = component "Фільтр автентифікації" "Перевіряє токен OAuth/JWT та роль користувача (UC-01, QR-06)" "FastAPI dependency, PyJWT"

                    exerciseCtl = component "Контролер вправ" "Приймає запити генерації вправ, обробки виконання та вступного тестування (UC-02, UC-03, UC-04, UC-07)" "FastAPI router"

                    reportCtl = component "Контролер звітності" "Приймає запити динаміки прогресу учня та статистики групи методиста (UC-08, UC-09)" "FastAPI router"

                }

                group "Шар застосунку й домену" {

                    onboardingSvc = component "Сервіс вступного тестування" "Визначає початковий рівень нового учня за результатами тесту (UC-02, FR-02)" "Python-модуль"

                    exerciseMgr = component "Керування вправою" "Координує генерацію вправи, оцінювання, адаптацію складності та розблокування просунутого етапу (UC-03, UC-04, UC-06, UC-07)" "Python-модуль"

                    acousticSvc = component "Сервіс акустичного аналізу" "Перевіряє якість сигналу, обчислює відхилення інтонування в центах і ритму в мс, класифікує помилки (UC-05, QR-02)" "Python-модуль"

                    reportMgr = component "Керування звітністю" "Перевіряє права доступу методиста до групи (QR-06), агрегує й фільтрує статистику (UC-08, UC-09)" "Python-модуль"

                }

                group "Шар інфраструктури" {

                    profileGroupRepos = component "Репозиторії профілів і груп" "Реалізують ІРепозиторійПрофілів та ІРепозиторійГруп для таблиць User, StudyGroup, StudentProfile (патерн Repository)" "Python, SQLAlchemy"

                    refAttemptRepos = component "Репозиторії довідників і спроб" "Реалізують ІРепозиторійДовідників та ІРепозиторійСпроб для EvaluationRule, ExerciseTemplate, ExerciseAttempt, AnalysisResult" "Python, SQLAlchemy"

                    storageAdapter = component "Адаптер хмарного сховища" "Реалізує ІХмарнеСховище: публікує завдання завантаження аудіо в чергу (патерн Adapter)" "Python, redis-py"

                }

            }



            db = container "База даних solfeggio_learning" "Таблиці User, StudyGroup, EvaluationRule, ExerciseTemplate, StudentProfile, ExerciseAttempt, AnalysisResult (ЛР № 4)" "MySQL 8" "Database"

            audioQueue = container "Черга завантаження аудіо" "Буфер завдань асинхронного завантаження аудіозаписів у хмарне сховище (виняток 6а UC-03)" "Redis Streams" "Queue"

            audioWorker = container "Обробник завантаження аудіо" "Асинхронно завантажує аудіозаписи з повторними спробами та оновлює URL спроби в БД" "Python (фоновий процес)"

        }



        // Рівень 1 - системний контекст (без технологій)

        student -> solfeggio "Проходить вступний тест, виконує вправи та переглядає прогрес"

        methodist -> solfeggio "Переглядає зведену статистику успішності закріпленої групи"

        solfeggio -> oauth "Перевіряє особу користувачів за обліковим записом Google"

        solfeggio -> cloudStorage "Зберігає аудіозаписи виконаних вправ учнів"



        // Рівень 2 - контейнери

        student -> clientApp "Виконує вправи, прослуховує еталон і переглядає прогрес" "HTTPS / Web Audio API"

        methodist -> clientApp "Переглядає й фільтрує статистику групи" "HTTPS"

        clientApp -> oauth "Перенаправляє користувача на вхід через Google" "OIDC/HTTPS"

        clientApp -> api "Викликає API генерації вправ, аналізу та звітності" "JSON/HTTPS"

        api -> oauth "Отримує відкриті ключі для перевірки токенів" "OIDC/HTTPS (JWKS)"

        api -> db "Читає й записує профілі, правила, шаблони, спроби й оцінки" "SQL/TCP"

        api -> audioQueue "Публікує завдання завантаження аудіозапису" "Redis" "Async"

        audioWorker -> audioQueue "Отримує завдання завантаження аудіо" "Redis" "Async"

        audioWorker -> cloudStorage "Завантажує аудіофайл співу учня" "S3 API/HTTPS"

        audioWorker -> db "Оновлює recording_url у таблиці ExerciseAttempt" "SQL/TCP"



        // Рівень 3 - компоненти Solfeggio API

        clientApp -> authFilter "Надсилає запити з токеном доступу" "JSON/HTTPS"

        authFilter -> oauth "Отримує ключі перевірки токенів" "OIDC/HTTPS (JWKS)"

        authFilter -> exerciseCtl "Передає авторизований запит учня"

        authFilter -> reportCtl "Передає авторизований запит звітності"

        exerciseCtl -> onboardingSvc "Викликає визначення початкового рівня"

        exerciseCtl -> exerciseMgr "Викликає генерацію та обробку вправи"

        reportCtl -> reportMgr "Викликає формування графіка або звіту групи"

        exerciseMgr -> acousticSvc "Передає аудіосигнал і параметри на аналіз"

        onboardingSvc -> profileGroupRepos "Оновлює початковий рівень профілю"

        onboardingSvc -> refAttemptRepos "Читає шкалу рівнів EvaluationRule"

        exerciseMgr -> profileGroupRepos "Читає й оновлює профіль учня"

        exerciseMgr -> refAttemptRepos "Читає шаблони й правила, зберігає спробу та результат"

        exerciseMgr -> storageAdapter "Передає аудіозапис на асинхронне збереження" "" "Async"

        reportMgr -> profileGroupRepos "Перевіряє права методиста й читає учнів групи"

        reportMgr -> refAttemptRepos "Читає історію оцінок для агрегації"

        profileGroupRepos -> db "Читає й записує User, StudyGroup, StudentProfile" "SQL/TCP"

        refAttemptRepos -> db "Читає й записує EvaluationRule, ExerciseTemplate, ExerciseAttempt, AnalysisResult" "SQL/TCP"

        storageAdapter -> audioQueue "Публікує подію завантаження аудіо" "Redis" "Async"



        // Розгортання (середовище Production)

        prod = deploymentEnvironment "Production" {

            deploymentNode "Пристрій користувача" "" "ПК (веб-браузер), Android або iOS" {

                clientInst = containerInstance clientApp

            }

            deploymentNode "Хмарна інфраструктура (EU VPS)" "" "Захищена приватна мережа, TLS 1.3" {

                deploymentNode "Сервер застосунків" "" "Ubuntu Server 24.04 LTS, Docker Engine" {

                    proxy = infrastructureNode "Зворотний проксі" "Завершення TLS, роздача статики PWA, маршрутизація /api" "nginx"

                    apiInst = containerInstance api

                    queueInst = containerInstance audioQueue

                    workerInst = containerInstance audioWorker

                }

                deploymentNode "Сервер бази даних" "" "Ubuntu Server 24.04 LTS" {

                    deploymentNode "СКБД" "" "MySQL 8 Community Server" {

                        dbInst = containerInstance db

                    }

                }

            }

            clientInst -> proxy "Завантажує PWA й надсилає запити до API" "HTTPS, порт 443"

            proxy -> apiInst "Передає запити до API" "HTTP, порт 8000"

        }

    }



    views {

        systemContext solfeggio "Context" "Діаграма системного контексту системи навчання сольфеджіо" {

            include *

            autoLayout lr 350 200

        }



        container solfeggio "Containers" "Діаграма контейнерів системи навчання сольфеджіо" {

            include *

            autoLayout tb 350 220

        }



        component api "Components" "Діаграма компонентів контейнера Solfeggio API" {

            include *

            exclude relationship==clientApp->oauth

            autoLayout tb 320 200

        }



        dynamic solfeggio "UC03" "Динамічна діаграма UC-03 «Виконати мелодичну вправу»" {

            student -> clientApp "Обирає стиль, прослуховує еталон і проспівує вправу"

            clientApp -> api "Надсилає запит на генерацію вправи за рівнем і стилем"

            api -> db "Зчитує профіль учня, шаблон вправи та правило оцінювання"

            clientApp -> api "Передає аудіозапис і виділені параметри тону на аналіз"

            api -> db "Зберігає спробу, результат аналізу та оновлений рівень профілю"

            api -> audioQueue "Публікує подію завантаження аудіозапису"

            audioWorker -> audioQueue "Отримує завдання завантаження аудіо"

            audioWorker -> cloudStorage "Завантажує аудіофайл у хмарне сховище"

            audioWorker -> db "Оновлює recording_url у таблиці ExerciseAttempt"

            autoLayout lr 350 200

        }



        deployment solfeggio prod "Deployment" "Діаграма розгортання, середовище Production" {

            include *

            exclude relationship==clientInst->apiInst

            autoLayout lr 350 200

        }



        styles {

            element "Element" {

                color #ffffff

            }

            element "Person" {

                shape Person

                background #08427b

            }

            element "Software System" {

                background #438dd5

            }

            element "External" {

                background #8b8b8b

            }

            element "Container" {

                background #438dd5

            }

            element "Browser" {

                shape WebBrowser

            }

            element "Database" {

                shape Cylinder

            }

            element "Queue" {

                shape Pipe

            }

            element "Component" {

                background #b7d6f4

                color #000000

            }

            element "Deployment Node" {

                color #000000

            }

            element "Infrastructure Node" {

                background #e5e5e5

                color #000000

            }

            relationship "Relationship" {

                style dashed

            }

            relationship "Async" {

                style dotted

            }

        }

    }



}


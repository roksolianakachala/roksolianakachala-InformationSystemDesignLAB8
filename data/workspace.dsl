workspace "ForestFire Monitor" "Модель C4 інформаційної системи моніторингу лісових територій та прогнозування ризику виникнення пожеж (ЛР № 8, Качала Р. М., ОІ-34)" {

  !impliedRelationships false

  model {
    // ---------- Особи: актори ЛР № 6 (спеціалізації актора «Користувач системи») ----------
    operator = person "Оператор моніторингу" "Контролює ризик і аномалії на карті, отримує попередження, створює події перевірки (UC-01, UC-05…UC-08)"
    forester = person "Лісник" "Переглядає призначені перевірки та реєструє результати обстеження закріплених територій (UC-01, UC-05, UC-09…UC-11)"
    analyst = person "Еколог-аналітик" "Аналізує історію прогнозів пожежного ризику та результатів перевірок за територією й періодом (UC-01, UC-05, UC-12)"
    admin = person "Адміністратор" "Керує обліковими записами й ролями, підключеннями до джерел даних і довідником територій (UC-01, UC-05, UC-13…UC-15)"

    // ---------- Зовнішні системи: ES-01, ES-02 (ЛР № 1), актори-системи ЛР № 6, канал email (ЛР № 4) ----------
    power = softwareSystem "NASA POWER" "Надає метеорологічні показники за координатами: температуру, вологість, швидкість вітру, опади (ES-01)" "External"
    firms = softwareSystem "NASA FIRMS" "Надає супутникові дані про теплові аномалії та активні осередки пожеж (ES-02)" "External"
    hist = softwareSystem "Джерело історичних даних" "Надає архівні метеорологічні дані за попередні періоди для прогнозування ризику (актор UC-04)" "External"
    mail = softwareSystem "Поштовий сервіс" "Доставляє попередження оператору моніторингу та іншим користувачам електронною поштою (канал «email» таблиці AlertRecipient)" "External"
    maps = softwareSystem "Картографічний сервіс OpenStreetMap" "Надає базові шари (тайли) карти для відображення територій" "External"

    // ---------- Розроблювана система ----------
    ffm = softwareSystem "ForestFire Monitor" "Моніторинг лісових територій, прогнозування пожежного ризику, попередження, організація перевірок та історія результатів" {
      !docs docs
      !adrs adrs

      web = container "Веб-застосунок" "Інтерфейс для всіх ролей: карта ризику й аномалій, попередження, події перевірки, реєстрація результатів, історія, адміністрування" "TypeScript, React, Leaflet (SPA)" "Browser"

      api = container "ForestFire API" "Автентифікація й рольовий доступ, логіка інтерактивних прецедентів UC-01, UC-05…UC-15, дані карти з часом останнього оновлення" "Python 3.12, FastAPI" {
        group "Шар представлення" {
          apiAuth = component "Автентифікація та контроль доступу" "Обробляє вхід (UC-01), перевіряє токен сесії й роль для кожного запиту (QR-03, CON-01)" "FastAPI dependency"
          monitoringCtl = component "Контролер моніторингу" "Запити карти, теплових аномалій і попереджень (UC-05…UC-07)" "FastAPI router"
          inspectionCtl = component "Контролер перевірок" "Створення подій перевірки, перегляд призначених перевірок, приймання результатів (UC-08…UC-10)" "FastAPI router"
          historyCtl = component "Контролер історії" "Запити історії прогнозів і перевірок за територією та періодом (UC-12)" "FastAPI router"
          adminCtl = component "Контролер адміністрування" "Користувачі й ролі, джерела даних, довідник територій (UC-13…UC-15)" "FastAPI router"
        }
        group "Шар застосунку й домену" {
          monitoringSvc = component "Сервіс моніторингу" "Збирає території, останні прогнози, аномалії й час останнього оновлення для карти (QR-01, QR-07)" "Python-модуль"
          inspectionMgr = component "Керування перевірками" "Створює подію перевірки й призначає лісника, повертає призначені перевірки (UC-08, UC-09)" "Python-модуль"
          resultMgr = component "Керування реєстрацією результату" "Перевіряє повноту даних, право лісника й стан завдання (UC-11), створює результат і завершує завдання (UC-10)" "Python-модуль"
          historySvc = component "Сервіс історії" "Вибирає історію прогнозів і результатів перевірок за період (UC-12)" "Python-модуль"
          adminSvc = component "Сервіс адміністрування" "Керує обліковими записами, ролями, параметрами джерел (DataSource) і територіями (UC-13…UC-15, QR-06)" "Python-модуль"
        }
        group "Шар інфраструктури" {
          apiRepos = component "Репозиторії MySQL (API)" "Реалізують ІРепозиторійЗавдань та репозиторії користувачів, сесій, територій, прогнозів, попереджень і журналу аудиту (патерн Repository)" "SQLAlchemy 2"
        }
      }

      worker = container "Сервіс збору даних і прогнозування" "За розкладом отримує метеодані й теплові аномалії, формує прогнози пожежного ризику та попередження, надсилає email (UC-02…UC-04, UC-07)" "Python 3.12, APScheduler (фоновий процес)" {
        group "Шар запуску" {
          scheduler = component "Планувальник оновлення" "Запускає за розкладом імпорт даних, прогнозування й формування попереджень (клас ПланувальникОновлення)" "APScheduler"
        }
        group "Шар застосунку й домену" {
          anomalyImport = component "Керування імпортом аномалій" "UC-03: отримує аномалії через порт ІДжерелоСупутниковихДаних, зберігає їх і фіксує час успішного оновлення (QR-02)" "Python-модуль"
          weatherImport = component "Керування імпортом метеоданих" "UC-02: отримує метеопоказники для контрольованих територій і зберігає спостереження" "Python-модуль"
          forecastSvc = component "Сервіс прогнозування ризику" "UC-04: обчислює оцінку ризику 0…100 за метео- та історичними даними й зберігає прогноз" "Python-модуль, pandas"
          alertSvc = component "Сервіс попереджень" "UC-07: формує попередження за критерієм ризику або тепловою аномалією, створює записи доставки" "Python-модуль"
        }
        group "Шар інфраструктури" {
          workerRepos = component "Репозиторії MySQL (збір даних)" "Реалізують ІРепозиторійАномалій і репозиторії спостережень, прогнозів, попереджень та джерел даних (патерн Repository)" "SQLAlchemy 2"
          firmsAdapter = component "Адаптер NASA FIRMS" "Реалізує ІДжерелоСупутниковихДаних: запит, перевірка формату, перетворення на ТепловаАномалія; винятки ДжерелоНедоступне, ПомилкаФормату (патерн Adapter)" "Python, httpx"
          powerAdapter = component "Адаптер NASA POWER" "Реалізує порт джерела метеоданих: запит за координатами й перетворення на МетеорологічнеСпостереження (патерн Adapter)" "Python, httpx"
          histAdapter = component "Адаптер джерела історичних даних" "Реалізує порт архівних метеоданих для прогнозування (патерн Adapter)" "Python, httpx"
          mailAdapter = component "Адаптер поштового сервісу" "Реалізує порт надсилання попередження електронною поштою (патерн Adapter)" "Python, smtplib"
        }
      }

      db = container "База даних ForestFire (mydb)" "Схема mydb ЛР № 4 (13 таблиць): користувачі й сесії, території, джерела, метеодані, аномалії, прогнози, попередження, перевірки, аудит" "MySQL Server 8.4" "Database"
    }

    // ---------- Рівень 1: системний контекст (без технологій) ----------
    operator -> ffm "Переглядає карту ризику й аномалій, отримує попередження, створює події перевірки"
    forester -> ffm "Переглядає призначені перевірки й реєструє їх результати"
    analyst -> ffm "Переглядає історію прогнозів і результатів перевірок"
    admin -> ffm "Керує користувачами, джерелами даних і довідником територій"
    ffm -> power "Отримує метеорологічні дані для контрольованих територій"
    ffm -> firms "Отримує дані про теплові аномалії"
    ffm -> hist "Отримує архівні метеодані для прогнозування"
    ffm -> mail "Надсилає попередження електронною поштою"
    ffm -> maps "Отримує базові шари карти"

    // ---------- Рівень 2: контейнери ----------
    operator -> web "Переглядає карту й попередження, створює події перевірки" "HTTPS"
    forester -> web "Переглядає перевірки й подає результати" "HTTPS"
    analyst -> web "Переглядає історію за територією й періодом" "HTTPS"
    admin -> web "Адмініструє користувачів, джерела й території" "HTTPS"
    web -> api "Викликає REST API з токеном сесії" "JSON/HTTPS"
    web -> maps "Завантажує тайли базової карти" "HTTPS"
    api -> db "Читає й записує дані прецедентів, сесії та журнал аудиту" "SQL/TCP"
    worker -> db "Зберігає спостереження, аномалії, прогнози й попередження; читає параметри джерел" "SQL/TCP"
    worker -> power "Запитує метеопоказники за координатами" "JSON/HTTPS"
    worker -> firms "Запитує теплові аномалії для області й періоду" "CSV/HTTPS"
    worker -> hist "Запитує архівні метеодані" "JSON/HTTPS"
    worker -> mail "Надсилає листи з попередженнями" "SMTP/TLS"

    // ---------- Рівень 3: компоненти ForestFire API ----------
    web -> apiAuth "Надсилає запити з токеном сесії" "JSON/HTTPS"
    apiAuth -> monitoringCtl "Передає дозволений запит"
    apiAuth -> inspectionCtl "Передає дозволений запит"
    apiAuth -> historyCtl "Передає дозволений запит"
    apiAuth -> adminCtl "Передає запит адміністратора"
    apiAuth -> apiRepos "Перевіряє облікові дані й сесію"
    monitoringCtl -> monitoringSvc "Запитує дані карти й попередження"
    inspectionCtl -> inspectionMgr "Створює подію або отримує призначені перевірки"
    inspectionCtl -> resultMgr "Передає результат перевірки"
    historyCtl -> historySvc "Запитує історію"
    adminCtl -> adminSvc "Передає адміністративну дію"
    monitoringSvc -> apiRepos "Читає території, прогнози, аномалії, час оновлення"
    inspectionMgr -> apiRepos "Зберігає подію, читає призначені перевірки"
    resultMgr -> apiRepos "Знаходить завдання, зберігає результат і статус"
    historySvc -> apiRepos "Читає історію прогнозів і перевірок"
    adminSvc -> apiRepos "Зберігає користувачів, джерела й території"
    apiRepos -> db "Читає й записує дані" "SQL/TCP"

    // ---------- Рівень 3: компоненти Сервісу збору даних і прогнозування ----------
    scheduler -> anomalyImport "Викликає оновитиАномалії(територія)"
    scheduler -> weatherImport "Запускає імпорт метеоданих"
    scheduler -> forecastSvc "Запускає прогнозування"
    anomalyImport -> firmsAdapter "Запитує аномалії через ІДжерелоСупутниковихДаних"
    anomalyImport -> workerRepos "Зберігає аномалії й фіксує час оновлення"
    anomalyImport -> alertSvc "Передає нові аномалії"
    weatherImport -> powerAdapter "Запитує метеопоказники"
    weatherImport -> workerRepos "Зберігає спостереження й час оновлення"
    forecastSvc -> histAdapter "Отримує архівні метеодані"
    forecastSvc -> workerRepos "Читає спостереження, зберігає прогнози"
    forecastSvc -> alertSvc "Передає нові прогнози"
    alertSvc -> workerRepos "Зберігає попередження й записи доставки"
    alertSvc -> mailAdapter "Передає попередження для каналу email"
    workerRepos -> db "Читає й записує дані" "SQL/TCP"
    firmsAdapter -> firms "Надсилає запит області й періоду" "CSV/HTTPS"
    powerAdapter -> power "Надсилає запит за координатами" "JSON/HTTPS"
    histAdapter -> hist "Надсилає запит архівних даних" "JSON/HTTPS"
    mailAdapter -> mail "Надсилає лист" "SMTP/TLS"

    // ---------- Розгортання ----------
    prod = deploymentEnvironment "Production" {
      deploymentNode "Пристрій користувача" "Робоче місце користувача будь-якої ролі" "ПК, ноутбук або планшет; сучасний веб-браузер" {
        webInst = containerInstance web
      }
      deploymentNode "Серверна інфраструктура лісового господарства" "Сервери організації в захищеній мережі" "Захищена мережа організації" {
        deploymentNode "Сервер застосунків" "Віртуальна машина для серверних контейнерів і проксі" "Ubuntu Server 24.04 LTS, Docker Engine" {
          proxy = infrastructureNode "Зворотний проксі" "Завершує TLS, роздає статичні файли SPA, маршрутизує /api" "nginx"
          deploymentNode "Docker-контейнер forestfire-api" "Автоматичний перезапуск після збою (restart: always)" "python:3.12-slim, Uvicorn" {
            apiInst = containerInstance api
          }
          deploymentNode "Docker-контейнер forestfire-worker" "Один екземпляр, щоб завдання розкладу не дублювалися" "python:3.12-slim" {
            workerInst = containerInstance worker
          }
        }
        deploymentNode "Сервер бази даних" "Окрема віртуальна машина з щоденним резервним копіюванням" "Ubuntu Server 24.04 LTS" {
          deploymentNode "СУБД" "Схема mydb (ЛР № 4)" "MySQL Server 8.4 LTS" {
            dbInst = containerInstance db
          }
        }
      }
    }
    webInst -> proxy "Завантажує SPA й надсилає запити до API" "HTTPS, порт 443"
    proxy -> apiInst "Передає запити /api" "HTTP, порт 8000"
  }

  views {
    systemContext ffm "Context" "Рівень 1. Діаграма системного контексту ForestFire Monitor" {
      include *
      autoLayout tb
    }

    container ffm "Containers" "Рівень 2. Діаграма контейнерів ForestFire Monitor" {
      include *
      // розташування задано вручну в редакторі Structurizr (зберігається у workspace.json)
    }

    component worker "ComponentsWorker" "Рівень 3. Діаграма компонентів контейнера «Сервіс збору даних і прогнозування»" {
      include *
      // розташування задано вручну в редакторі Structurizr (зберігається у workspace.json)
    }

    component api "ComponentsAPI" "Рівень 3. Діаграма компонентів контейнера «ForestFire API»" {
      include *
      autoLayout tb
    }

    dynamic ffm "UC10" "Динамічна діаграма UC-10 «Зареєструвати результат перевірки» (рівень контейнерів)" {
      forester -> web "Заповнює й подає форму результату перевірки"
      web -> api "Надсилає результат перевірки з токеном сесії"
      api -> db "Перевіряє сесію та роль лісника"
      api -> db "Читає завдання на перевірку за ідентифікатором"
      api -> db "Зберігає результат і статус «завершена» в одній транзакції"
      api -> db "Записує дію до журналу аудиту"
      api -> web "Повертає підтвердження реєстрації або причину відмови"
      autoLayout lr
    }

    deployment ffm prod "Deployment" "Діаграма розгортання ForestFire Monitor, середовище Production" {
      include *
      // запити від браузера проходять через зворотний проксі
      exclude "webInst -> apiInst"
      autoLayout lr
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
        background #1168bd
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
    }
  }

}

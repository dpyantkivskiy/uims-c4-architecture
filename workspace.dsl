workspace "UIMS" "Модель C4 інформаційної системи управління інфраструктурою університету (UIMS)" {

  !impliedRelationships false

  model {
    // Особи — основні актори з ЛР № 6
    initiator = person "Представник підрозділу" "Реєструє заявки про дефекти приміщень та відстежує статус їх виконання"
    engineer = person "Інженер" "Реєструє дефекти, проводить огляд, формує альтернативні варіанти ремонту та планує графік робіт"
    head = person "Керівник господарської служби" "Обирає й затверджує оптимальний варіант ремонту за рейтингом та переглядає журнал аудиту"
    financier = person "Фінансовий фахівець" "Перевіряє кошторис на відповідність бюджетним лімітам та узгоджує фінансування"
    commission = person "Приймальна комісія" "Проводить інспекцію якості ремонту, оформлює акт приймання та знімає блокування з аудиторії"
    contractor = person "Підрядник" "Переглядає затверджений обсяг робіт і фіксує етапи виконання ремонту"

    // Зовнішні системи — другорядні актори з ЛР № 6 (ES-01..ES-03)
    scheduleSys = softwareSystem "Система університетського розкладу" "Надає дані про заплановані заняття й кількість студентів (ES-01)" "External"
    campusMap = softwareSystem "Інтерактивна карта корпусів" "Забезпечує прив'язку дефекту до корпусу, поверху та приміщення (ES-02)" "External"
    financeSys = softwareSystem "Система фінансів та закупівель" "Надає ліміти бюджету та приймає затверджені плани витрат (ES-03)" "External"

    // Розроблювана система UIMS
    uims = softwareSystem "UIMS" "Автоматизована система фіксації дефектів, планування та пріоритезації ремонтних робіт інфраструктури університету" {
      web = container "Веб-застосунок" "Адаптивний інтерфейс (від 320px) для всіх ролей системи (CON-04, QR-02)" "TypeScript, React (SPA)" "Browser"

      api = container "UIMS API" "Модульний моноліт: логіка прецедентів, розрахунок рейтингу пріоритетності, RBAC та аудит" "Java 21, Spring Boot" {
        group "Шар представлення" {
          authFilter = component "Фільтр автентифікації та RBAC" "Перевіряє JWT-токен і ролеві права доступу (UC-01, FR-01, CON-02)" "Spring Security, JWT"
          defectCtl = component "Контролер заявок і варіантів" "Приймає запити реєстрації дефектів, варіантів ремонту та приймання (UC-02..UC-04, UC-09, UC-10)" "Spring Web REST Controller"
          financeCtl = component "Контролер фінансів та аудиту" "Приймає запити затвердження варіантів, фінансування й журналу аудиту (UC-06, UC-07, UC-12)" "Spring Web REST Controller"
          scheduleCtl = component "Контролер планування робіт" "Приймає запити планування графіку та підбору вільних вікон (UC-08, UC-11)" "Spring Web REST Controller"
        }
        group "Шар застосунку й домену" {
          repairMgr = component "Керування варіантами ремонту" "Координує сценарії заявок, валідацію варіантів і приймання робіт (UC-02..UC-04, UC-09, UC-10)" "Spring Service"
          prioritySvc = component "Сервіс пріоритезації" "Паралельно оцінює безпеку й вплив на розклад/прохідність, обчислює рейтинг (UC-05, UC-08, UC-11)" "Spring Service"
          financeAuditSvc = component "Сервіс фінансів та аудиту" "Перевіряє ліміти бюджету, змінює статуси та веде незмінний аудит (UC-06, UC-07, UC-12)" "Spring Service"
        }
        group "Шар інфраструктури" {
          repos = component "Репозиторії MySQL" "Реалізують ІРепозиторійЗаявок та ІРепозиторійПриміщень для БД uims_db (патерн Repository)" "Spring Data JPA, Hibernate"
          scheduleAdapter = component "Адаптер системи розкладу" "Реалізує ІПостачальникРозкладу: звертається до REST API розкладу лише на читання (патерн Adapter, CON-01)" "Spring RestClient"
          externalAdapters = component "Адаптери карти та фінансів" "Інтеграція з картою корпусів (ES-02) та системою фінансів (ES-03)" "Spring RestClient"
        }
      }

      syncWorker = container "Синхронізатор розкладу" "Фонове оновлення локальної копії розкладу раз на 24 години (QR-03)" "Java 21, Spring Boot (Scheduled Worker)"
      db = container "База даних uims_db" "Таблиці users, rooms, schedules, defect_requests, repair_options, acceptance_acts, audit_logs (ЛР № 4)" "MySQL 8" "Database"
    }

    // Рівень 1 — системний контекст (без технологій)
    initiator -> uims "Реєструє заявки про дефекти та переглядає їхній статус"
    engineer -> uims "Реєструє дефекти, формує альтернативи ремонту та планує графік"
    head -> uims "Затверджує варіанти ремонту за рейтингом та переглядає аудит"
    financier -> uims "Перевіряє кошториси та узгоджує фінансування"
    commission -> uims "Оформлює акти приймання та знімає блокування аудиторій"
    contractor -> uims "Переглядає обсяг робіт і відмічає етапи виконання"
    uims -> scheduleSys "Отримує дані про заплановані заняття та вільні вікна"
    uims -> campusMap "Отримує коди корпусів і приміщень для прив'язки заявок"
    uims -> financeSys "Перевіряє бюджетні ліміти та передає затверджені кошториси"

    // Рівень 2 — контейнери
    initiator -> web "Працює з заявками через браузер" "HTTPS"
    engineer -> web "Вносить варіанти ремонту та планує роботи" "HTTPS"
    head -> web "Переглядає рейтинг і затверджує варіанти" "HTTPS"
    financier -> web "Узгоджує фінансування" "HTTPS"
    commission -> web "Фіксує результати перевірки якості" "HTTPS"
    contractor -> web "Оновлює етапи виконання робіт" "HTTPS"

    web -> api "Викликає REST API із JWT-токеном" "JSON/HTTPS"
    api -> db "Читає й записує дані заявок, варіантів, актів та аудиту" "JDBC / TCP"
    api -> scheduleSys "Запитує актуальний розклад занять (лише читання)" "REST / HTTPS"
    api -> campusMap "Отримує ідентифікатори приміщень" "REST / HTTPS"
    api -> financeSys "Перевіряє ліміт бюджету та передає план витрат" "REST / HTTPS"
    syncWorker -> scheduleSys "Синхронізує розклад кожні 24 години" "REST / HTTPS" "Async"
    syncWorker -> db "Оновлює таблицю schedules" "JDBC / TCP" "Async"

    // Рівень 3 — компоненти UIMS API
    web -> authFilter "Надсилає запити з JWT-токеном" "JSON/HTTPS"
    authFilter -> defectCtl "Передає авторизований запит"
    authFilter -> financeCtl "Передає авторизований запит"
    authFilter -> scheduleCtl "Передає авторизований запит"
    defectCtl -> repairMgr "Викликає"
    financeCtl -> financeAuditSvc "Викликає"
    scheduleCtl -> prioritySvc "Викликає"
    repairMgr -> prioritySvc "Ініціює розрахунок рейтингу (UC-05)"
    repairMgr -> repos "Читає й зберігає заявки, варіанти та акти"
    repairMgr -> externalAdapters "Перевіряє код приміщення"
    prioritySvc -> repos "Читає приміщення та оновлює рейтинг"
    prioritySvc -> scheduleAdapter "Отримує заняття аудиторії"
    financeAuditSvc -> repos "Оновлює статуси та записує журнал аудиту"
    financeAuditSvc -> externalAdapters "Звіряє ліміт і передає кошторис"
    repos -> db "Виконує SQL-запити" "JDBC / TCP"
    scheduleAdapter -> scheduleSys "Запитує розклад API" "REST / HTTPS"
    externalAdapters -> campusMap "Запитує дані корпусів" "REST / HTTPS"
    externalAdapters -> financeSys "Передає план витрат" "REST / HTTPS"

    // Розгортання — середовище Production
    prod = deploymentEnvironment "Production" {
      deploymentNode "Пристрій користувача" "" "ПК або смартфон, веб-браузер" {
        webInst = containerInstance web
      }
      deploymentNode "Дата-центр університету" "" "Внутрішня мережа університету" {
        deploymentNode "Сервер застосунків" "" "Ubuntu Server 24.04 LTS, Docker Engine" {
          proxy = infrastructureNode "Зворотний проксі" "TLS-термінація, роздача SPA, маршрутизація /api" "Nginx"
          apiInst = containerInstance api
          syncInst = containerInstance syncWorker
        }
        deploymentNode "Сервер бази даних" "" "Ubuntu Server 24.04 LTS" {
          deploymentNode "СКБД" "" "MySQL 8 Community Server" {
            dbInst = containerInstance db
          }
        }
      }
    }
    webInst -> proxy "Завантажує SPA та надсилає API-запити" "HTTPS, порт 443"
    proxy -> apiInst "Передає API-запити" "HTTP, порт 8080"
  }

  views {
    systemContext uims "Context" "Діаграма системного контексту UIMS" {
      include *
      autoLayout lr
    }

    container uims "Containers" "Діаграма контейнерів UIMS" {
      include *
      autoLayout tb
    }

    component api "Components" "Діаграма компонентів контейнера UIMS API" {
      include *
    }

    dynamic uims "UC04" "Динамічна діаграма UC-04 «Сформувати альтернативні варіанти ремонту» (з UC-05)" {
      engineer -> web "Вносить альтернативні варіанти ремонту та кошториси"
      web -> api "Надсилає POST-запит із варіантами ремонту та JWT-токеном"
      api -> db "Зчитує заявку та зберігає варіанти в repair_options"
      api -> db "Визначає тип приміщення за таблицею rooms"
      api -> scheduleSys "Запитує заплановані заняття для навчальної аудиторії (UC-05)"
      api -> db "Оновлює priority_rating та переводить статус заявки на inspected"
      autoLayout lr
    }

    deployment uims prod "Deployment" "Діаграма розгортання UIMS, середовище Production" {
      include *
      exclude relationship==webInst->apiInst
      autoLayout lr
    }

    styles {
      element "Deployment Node" {
        color #000000
      }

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
      element "Component" {
        background #b7d6f4
        color #000000
      }
      element "Infrastructure Node" {
        background #e5e5e5
        color #000000
      }
      relationship "Relationship" {
        style dashed
        routing Orthogonal
      }
      relationship "Async" {
        style dotted
      }
    }
  }

}

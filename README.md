# Універсальний Terraform-модуль RDS та Aurora

`modules/rds` створює приватну базу в наявній VPC. `use_aurora = false` створює одну керовану RDS instance. `use_aurora = true` створює Aurora Cluster та початковий writer. Для кожного режиму доступні PostgreSQL та MySQL.

Модуль додає DB Subnet Group, Security Group і параметри обраного рушія. Для Aurora PostgreSQL параметри зберігаються у cluster parameter group. Для Aurora MySQL `general_log`, `max_connections` і `sort_buffer_size` налаштовуються в DB instance parameter group. [Параметри Aurora PostgreSQL](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraPostgreSQL.Reference.ParameterGroups.html) · [Параметри Aurora MySQL](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Reference.ParameterGroups.html) Звичайний RDS використовує одну DB parameter group. Пароль створює RDS у Secrets Manager. Terraform повертає ARN секрету та адресу бази.

## Використання модуля

```hcl
module "rds" {
  source = "./modules/rds"

  identifier          = "example-rds-postgres"
  vpc_id              = "vpc-036f83c1f8824e56e"
  subnet_ids          = ["subnet-0ce0497c02f8d245d", "subnet-0736c054da48d3a5a"]
  allowed_ipv4_cidrs  = ["10.0.4.0/24", "10.0.5.0/24"]
  engine              = "postgres"
  use_aurora          = false
  instance_class      = "db.t4g.micro"
}
```

Передай приватні підмережі з однієї VPC щонайменше у двох зонах доступності. Для підключення застосунку можна передати його Security Group через `allowed_security_group_ids`. Якщо обидва списки джерел порожні, вхід до бази закритий. PostgreSQL слухає на порту 5432, MySQL на 3306.

Корінь проєкту підключає модуль RDS і використовує VPC та бекенд із ДЗ 5. Інші модулі й чарт із попереднього ДЗ залишені в дереві проєкту для повторного використання. Коренева конфігурація їх не розгортає.

## Усі змінні

| Змінна | Тип | За замовчуванням | Призначення |
| --- | --- | --- | --- |
| `identifier` | string | обов’язкова | Унікальний ідентифікатор бази або кластера. |
| `vpc_id` | string | обов’язкова | ID наявної VPC. |
| `subnet_ids` | set(string) | обов’язкова | ID приватних підмереж у різних AZ. |
| `allowed_ipv4_cidrs` | set(string) | `[]` | Довірені IPv4-мережі, з яких відкривається порт БД. |
| `allowed_security_group_ids` | set(string) | `[]` | Security Groups клієнтів, яким дозволено доступ. |
| `use_aurora` | bool | `false` | Перемикає RDS instance на Aurora Cluster. |
| `engine` | string | `postgres` | Родина рушія `postgres` або `mysql`. Для Aurora модуль вибирає відповідний AWS engine. |
| `engine_version` | string | `null` | Версія для обраного рушія. AWS вибирає стандартну версію, якщо залишити `null`. Для повторюваних розгортань вкажи конкретну версію. |
| `instance_class` | string | `null` | Якщо не задано, RDS використовує `db.t4g.micro`, Aurora — `db.r6g.large`. |
| `multi_az` | bool | `false` | Для RDS додає standby, для Aurora — reader у другій AZ. |
| `database_name` | string | `appdb` | Назва початкової БД. |
| `master_username` | string | `dbadmin` | Ім’я адміністратора. Пароль керується через Secrets Manager. |
| `allocated_storage` | number | `20` | Розмір gp3 у GiB для звичайного RDS. |
| `backup_retention_period` | number | `7` | Тривалість збереження резервних копій у днях, від 1 до 35. |
| `deletion_protection` | bool | `true` | Захист від видалення. |
| `skip_final_snapshot` | bool | `false` | Чи обходитися без фінального знімка під час видалення. |
| `parameters` | object | `{}` | Необов’язкові перевизначення параметрів рушія, описані нижче. |
| `tags` | map(string) | `{}` | Теги AWS-ресурсів. |
| `region` | string | `us-east-1` | Регіон AWS-провайдера в кореневій конфігурації. |
| `allowed_account_ids` | list(string) | `["703697786238"]` | Список акаунтів AWS, дозволених кореневому провайдеру. |

| Поле `parameters` | Тип | Дефолт | Де застосовується |
| --- | --- | --- | --- |
| `max_connections` | number | `100` | PostgreSQL та MySQL. Для PostgreSQL зміна потребує перезавантаження. |
| `log_statement` | string | `"none"` | PostgreSQL. Допустимі `none`, `ddl`, `mod`, `all`. |
| `work_mem` | number | `4096` | PostgreSQL. Пам’ять операції в KiB. |
| `general_log` | bool | `false` | MySQL. Вмикає журнал запитів. |
| `sort_buffer_size` | number | `262144` | MySQL. Буфер сортування в байтах. |

Виходи `connection`, `master_secret_arn`, `security_group_id` і `subnet_group_name` містять дані для підключення. Виконуй перевірку доступу з VPC. Для отримання пароля клієнту потрібен окремий дозвіл на читання секрету.

## Запуск через GoIT CloudShell

1. Увійди в AWS з MFA, відкрий CloudShell у **US East (N. Virginia)** й перейди в папку проєкту. Потрібні Terraform 1.13+ та чинні дозволи GoIT на RDS, EC2 Security Groups і RDS-managed secrets у Secrets Manager.
2. Перевір, що VPC, три приватні підмережі, S3-бакет і таблиця DynamoDB з ДЗ 5 ще існують. Якщо ДЗ 5 відтворено, онови ID підмереж і VPC у `terraform.tfvars`. Корінь використовує окремий ключ стейту `lesson-db-module/terraform.tfstate`.
3. Для тестового розгортання скопіюй приклад. У ньому захист від видалення вимкнений і фінальний знімок пропускається. Модуль за замовчуванням вмикає ці механізми.

```bash
cp -n terraform.tfvars.example terraform.tfvars
export PATH="$HOME/bin:$PATH"
export AWS_REGION=us-east-1
export TF_DATA_DIR="$(mktemp -d /tmp/lesson-db-module.XXXXXX)"

terraform init \
  -backend-config="region=us-east-1" \
  -backend-config="bucket=goit-lesson-5-703697786238-pidnebesnyi-volodymyr" \
  -backend-config="dynamodb_table=terraform-locks-pidnebesnyi-volodymyr"

terraform validate
terraform plan -out=db.tfplan
terraform apply db.tfplan
terraform output
```

На етапі плану для RDS має бути `aws_db_instance.this`. Для Aurora мають бути `aws_rds_cluster.this` та `aws_rds_cluster_instance.writer`. За `multi_az = true` для Aurora буде також `aws_rds_cluster_instance.reader`.

## Як змінити тип бази

| Режим | `use_aurora` | `engine` |
| --- | --- | --- |
| RDS PostgreSQL | `false` | `postgres` |
| RDS MySQL | `false` | `mysql` |
| Aurora PostgreSQL | `true` | `postgres` |
| Aurora MySQL | `true` | `mysql` |

За зміни рушія перевір доступні `engine_version` і `instance_class` для вибраного регіону. Версія звичайного MySQL і версія Aurora MySQL мають різний формат. Щоб перевірити інший режим зі своїм ресурсом, використай інший `identifier` та окремий backend key. Наприклад, в іншій копії проєкту при `terraform init` додай `-backend-config="key=lesson-db-module/aurora.tfstate"`. Зміна `use_aurora` або рушія в стейті чинної бази може призвести до її заміни. Дані між базами треба переносити окремо.

## Видалення та здача

Після перевірки створи `terraform plan -destroy -out=cleanup.tfplan`. Переконайся, що план містить лише ресурси цього модуля. Застосуй `terraform apply cleanup.tfplan`. Якщо залишив захист від видалення, спершу задай `deletion_protection = false` та застосуй цю зміну окремо. За замовчуванням фінальний знімок має ім’я `<identifier>-final`. Якщо знімок із таким ім’ям уже існує, скопіюй його під новим іменем перед очищенням старого знімка, якщо треба зберегти резервну копію.

Для LMS прикріпи ZIP `lesson-db-module_<ПІБ>.zip` і посилання на GitHub-гілку `lesson-db-module`. Додай `.terraform.lock.hcl`, який згенерує `terraform init`. Локальні `.tfvars`, плани, стейт і секрети залиш поза Git та архівом.

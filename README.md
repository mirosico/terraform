# AWS + Cloudflare Infrastructure with Terraform

Terraform конфігурація для розгортання інфраструктури в AWS з DNS делегацією через Cloudflare.

## Що створюється

- **AWS VPC** з публічним subnet, Internet Gateway
- **2 EC2 інстанси:**
  - `web_server` - Nginx (HTTP/HTTPS доступ з інтернету)
  - `app` - Python застосунок на порту 8080 (доступ тільки з web_server)
- **Security Groups** з налаштованими правилами
- **Route53 Hosted Zone** для субдомену
- **Cloudflare NS записи** для DNS делегації
- **SSH Key Pair** для доступу до серверів

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.11
- AWS Account з [configured credentials](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-files.html)
- [Cloudflare Account](https://dash.cloudflare.com/sign-up) з доменом
- [Terraform Cloud Account](https://app.terraform.io/signup) (безкоштовно)
- SSH key pair

## Налаштування

### 1. Backend Configuration

1. Створіть організацію та workspace на https://app.terraform.io
2. Скопіюйте та налаштуйте backend:
```bash
cp backend.tf.example backend.tf
# Відредагуйте backend.tf - замініть YOUR_ORG_NAME та YOUR_WORKSPACE_NAME
```

3. Налаштуйте автентифікацію:
```bash
terraform login
```

### 2. Додайте змінні в Terraform Cloud Workspace

Перейдіть у Variables вашого workspace та додайте:

#### Environment Variables:
- `AWS_ACCESS_KEY_ID` (sensitive)
- `AWS_SECRET_ACCESS_KEY` (sensitive)
- `AWS_DEFAULT_REGION` = `eu-west-1`

#### Terraform Variables:
- `cloudflare_api_token` (sensitive) - отримайте на https://dash.cloudflare.com/profile/api-tokens
- `cloudflare_account_id` (sensitive) - знайдіть в Cloudflare Dashboard
- `ssh_public_key` - вміст вашого публічного SSH ключа
- `domain_name` - ваш домен в Cloudflare (наприклад: `example.com`)
- `subdomain` - субдомен для Route53 (наприклад: `internal`)

### 3. Локальні змінні (опціонально)

Створіть `terraform.tfvars`:
```hcl
aws_region = "eu-west-1"
domain_name = "example.com"
subdomain = "internal"
allowed_ssh_cidr = "YOUR_IP/32"  # обмежте SSH доступ до вашої IP

# Інші змінні (credentials) налаштовані в Terraform Cloud
```

## Розгортання

```bash
# Ініціалізація (перша команда)
terraform init

# Перевірка плану
terraform plan

# Застосування
terraform apply

# Зберігайте outputs
terraform output > outputs.txt
```

## Підключення до серверів

Після `terraform apply` отримайте IP адреси:
```bash
terraform output web_server_public_ip
terraform output app_public_ip
terraform output ssh_connection_web_server
terraform output ssh_connection_app
```

SSH:
```bash
ssh -i ~/.ssh/your-key ubuntu@<web_server_ip>
ssh -i ~/.ssh/your-key ubuntu@<app_ip>
```

## Тестування

### Web Server
```bash
curl http://<web_server_ip>
# або через DNS (після пропагації)
curl http://web.internal.example.com
```

### App Server (з web_server)
```bash
ssh -i ~/.ssh/your-key ubuntu@<web_server_ip>
curl http://<app_private_ip>:8080
```

## Структура файлів

```
.
├── backend.tf.example      # Template для backend конфігурації
├── backend.tf              # Terraform Cloud backend (не комітиться)
├── providers.tf            # AWS + Cloudflare providers
├── variables.tf            # Змінні
├── main.tf                 # Ресурси
├── outputs.tf              # Outputs
├── terraform.tfvars.example # Template для змінних
├── terraform.tfvars        # Локальні змінні (не комітиться)
└── .gitignore              # Ігнорування чутливих файлів
```

## Security Groups

### web_server
- **Ingress:** HTTP (80), HTTPS (443), SSH (22)
- **Source:** 0.0.0.0/0 (змініть `allowed_ssh_cidr` для обмеження SSH)

### app
- **Ingress:** Port 8080 (тільки з web_server SG), SSH (22)
- **Source:** web_server security group, `allowed_ssh_cidr`

## DNS

Після створення інфраструктури:
1. NS записи автоматично додаються в Cloudflare
2. DNS пропагація займає до 24-48 годин
3. Перевірте: `dig web.internal.example.com`

## Очищення

```bash
terraform destroy
```

**Увага:** Це видалить всю інфраструктуру!

## Змінні

| Змінна | Опис | За замовчуванням |
|--------|------|------------------|
| `aws_region` | AWS регіон | `eu-west-1` |
| `cloudflare_api_token` | Cloudflare API token | - |
| `cloudflare_account_id` | Cloudflare Account ID | - |
| `domain_name` | Cloudflare домен | `example.com` |
| `subdomain` | Субдомен для Route53 | `internal` |
| `ssh_public_key` | SSH публічний ключ | - |
| `allowed_ssh_cidr` | CIDR для SSH доступу | `0.0.0.0/0` |
| `vpc_cidr` | VPC CIDR block | `10.0.0.0/16` |
| `public_subnet_cidr` | Public subnet CIDR | `10.0.1.0/24` |
| `instance_type` | EC2 instance type | `t3.micro` |
| `ami_id` | Ubuntu 22.04 LTS AMI | `ami-0d64bb532e0502c46` |


# NT548 – Lab 01: Terraform & CloudFormation triển khai hạ tầng AWS

**Môn:** Công nghệ DevOps và Ứng dụng (NT548.R11) – **Nhóm 10**

| STT | Họ và tên | MSSV |
|---|---|---|
| 1 | Hoàng Xuân Đồng | 23520297 |
| 2 | Nguyễn Lê Trọng Nhân | 23521081 |
| 3 | Nguyễn Hữu Phước | 23521233 |

## Kiến trúc

```
                     Internet
                        │
                 ┌──────┴──────┐
                 │ Internet GW │
                 └──────┬──────┘
 VPC 10.0.0.0/16        │
 ┌──────────────────────┼─────────────────────────────┐
 │  Public Subnet 10.0.1.0/24   (Public RT: 0/0 → IGW)│
 │   ├─ Public EC2 (bastion)  SG: SSH(22) từ 1 IP     │
 │   └─ NAT Gateway (+ Elastic IP)                    │
 │                         │                           │
 │  Private Subnet 10.0.2.0/24  (Private RT: 0/0 → NAT)│
 │   └─ Private EC2           SG: chỉ nhận từ Public SG│
 └────────────────────────────────────────────────────┘
```

## Cấu trúc thư mục

```
terraform/            # Terraform – mỗi dịch vụ là 1 module
  main.tf, variables.tf, outputs.tf, versions.tf
  modules/{vpc, nat-gateway, route-tables, security-groups, ec2}
cloudformation/       # CloudFormation – nested stacks, mỗi dịch vụ 1 template
  main.yaml           # root stack
  templates/{vpc, nat-gateway, route-tables, security-groups, ec2}.yaml
  deploy.sh, destroy.sh
tests/test_infra.sh   # test cases dùng chung cho cả 2 công cụ
docs/screenshots/     # ảnh minh chứng cho báo cáo
```

## Yêu cầu

- AWS CLI, Terraform ≥ 1.3, tài khoản AWS (Learner Lab: region `us-east-1`).
- Credentials AWS đã cấu hình (`~/.aws/credentials` gồm access key, secret key và **session token**).
- Key pair `vockey` (Learner Lab) và file `labsuser.pem` (chmod 400) để SSH.
- IP công khai của bạn: `curl ifconfig.me` → dùng dạng `x.x.x.x/32`.

## Chạy bằng Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # sửa allowed_ssh_cidrs = ["<IP>/32"]
terraform init
terraform plan
terraform apply
terraform output
```

Xóa hạ tầng: `terraform destroy`

## Chạy bằng CloudFormation

```bash
cd cloudformation
./deploy.sh <IP>/32        # validate → package lên S3 → deploy stack "nt548-cfn"
./destroy.sh               # xóa stack
```

> Lưu ý: CloudFormation không chỉnh được rule của Default SG tự tạo của VPC, nên template tạo thêm
> một SG mặc định `<prefix>-default-sg` (chỉ cho traffic nội bộ). Terraform dùng `aws_default_security_group`
> để khóa chặt chính Default SG của VPC.

## Test cases

```bash
./tests/test_infra.sh tf-nt548  <IP>/32     # sau khi apply bằng Terraform
./tests/test_infra.sh cfn-nt548 <IP>/32     # sau khi deploy bằng CloudFormation
```

Script kiểm tra: VPC, 2 Subnet, IGW, Default SG, Public/Private Route Table (đúng route IGW/NAT),
NAT Gateway (available + có EIP), Security Groups (SSH chỉ từ 1 IP, Private chỉ nhận từ Public SG),
EC2 (trạng thái, subnet, public IP), và kết nối thực tế: SSH → Public EC2, SSH Public → Private (bastion),
Private ra Internet qua NAT, Public ra Internet qua IGW.

## SSH vào Private EC2 qua Public EC2 (bastion)

```bash
chmod 400 ~/.ssh/labsuser.pem
ssh-add ~/.ssh/labsuser.pem
ssh -A ec2-user@<PUBLIC_IP>        # -A: chuyển tiếp ssh-agent, không cần copy key lên bastion
ssh ec2-user@<PRIVATE_IP>          # chạy bên trong Public EC2
```

## Bảo mật

- SSH vào Public EC2 chỉ từ 1 IP cụ thể (biến bị chặn `0.0.0.0/0`).
- Private EC2 không có public IP; Private SG chỉ nhận từ Public SG.
- IMDSv2 bắt buộc; key SSH không bao giờ lưu trong repo (`.gitignore`).

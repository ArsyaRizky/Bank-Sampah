# EcoWaste Bank - Database Setup Guide

## Database Overview

The EcoWaste Bank system uses MySQL database with a comprehensive schema designed for waste management and banking operations.

## Database Structure

### Core Tables (18 tables total)

1. **users** - User accounts (admin, petugas, nasabah)
2. **waste_categories** - Categories of waste (Plastik, Kertas, Logam, Kaca, Elektronik)
3. **waste_types** - Specific waste types with pricing
4. **transactions** - Waste deposit transactions
5. **transaction_details** - Detailed items in each transaction
6. **withdrawals** - Money withdrawal requests
7. **notifications** - User notifications
8. **rewards** - Badge and reward system
9. **user_rewards** - Rewards earned by users
10. **schedules** - Operational and pickup schedules
11. **locations** - Bank sampah branch locations
12. **articles** - Educational articles
13. **complaints** - Customer complaints and feedback
14. **faqs** - Frequently asked questions
15. **system_settings** - System configuration
16. **activity_logs** - User activity tracking

## Installation Steps

### 1. Create Database

```sql
CREATE DATABASE IF NOT EXISTS ecowastebank;
USE ecowastebank;
```

### 2. Import Schema

Run the main schema file to create all tables:

```bash
mysql -u root -p ecowastebank < database/ecowastebank.sql
```

Or via phpMyAdmin:
- Open phpMyAdmin
- Select the `ecowastebank` database
- Go to Import tab
- Choose `database/ecowastebank.sql`
- Click "Go"

### 3. Populate Production Data (Optional)

To add sample production-ready data:

```bash
mysql -u root -p ecowastebank < database/populate_production_data.sql
```

## Production Data Included

### Users (13 accounts)
- **Admin**: admin@ecowastebank.com
- **Officers**: petugas1@ecowastebank.com, petugas2@ecowastebank.com
- **Customers**: nasabah1-10@email.com

**Default Password for All Users**: `password123`

### Waste Types (21 types)
- Plastik: 5 types (PET, HDPE, PP, PVC, Kantong)
- Kertas: 5 types (Koran, Kardus, HVS, Buku, Duplex)
- Logam: 5 types (Aluminium, Besi, Tembaga, Kuningan, Seng)
- Kaca: 3 types (Bening, Warna, Pecahan)
- Elektronik: 3 types (Baterai, Kabel, Komponen)

### Transactions (15 sample transactions)
- Various deposit transactions with realistic data
- Transaction details with multiple waste types
- Date range: January 2-4, 2026

### Other Data
- 5 Withdrawal requests (3 completed, 2 pending)
- 9 Notifications for various users
- 5 Branch locations across Jakarta and surrounding areas
- 11 Operational and pickup schedules
- 5 Educational articles
- 10 FAQ entries
- System settings and configurations

## Database Configuration

Update your `backend/config/database.php`:

```php
<?php
define('DB_HOST', 'localhost');
define('DB_NAME', 'ecowastebank');
define('DB_USER', 'root');
define('DB_PASS', ''); // Your MySQL password
define('DB_CHARSET', 'utf8mb4');
```

## User Levels and Points

The system automatically assigns user levels based on points:

- **Bronze**: 0-100 points
- **Silver**: 101-500 points
- **Gold**: 501-1000 points
- **Platinum**: >1000 points

Points are earned at a rate of **10 points per kg** of waste deposited.

## Price List (Sample Data)

### Plastik
- Botol PET: Rp 3,000/kg
- Plastik PP: Rp 2,500/kg
- Plastik HDPE: Rp 2,800/kg
- PVC: Rp 2,200/kg
- Kantong Plastik: Rp 1,500/kg

### Kertas
- Kertas HVS: Rp 3,000/kg
- Kardus: Rp 2,500/kg
- Koran: Rp 2,000/kg
- Buku: Rp 1,800/kg
- Duplex: Rp 1,500/kg

### Logam
- Tembaga: Rp 75,000/kg
- Kuningan: Rp 45,000/kg
- Kaleng Aluminium: Rp 5,000/kg
- Seng: Rp 4,000/kg
- Besi Campur: Rp 3,500/kg

### Kaca
- Botol Kaca Bening: Rp 1,000/kg
- Botol Kaca Warna: Rp 800/kg
- Pecahan Kaca: Rp 500/kg

### Elektronik
- Komponen Elektronik: Rp 12,000/kg
- Kabel Listrik: Rp 8,000/kg
- Baterai: Rp 500/pcs

## Features Supported by Database

✅ User Management (RBAC: Admin, Petugas, Nasabah)
✅ Waste Type Management with Categories
✅ Transaction Recording with Details
✅ Balance and Points Tracking
✅ Withdrawal System (Cash, E-wallet, Goods)
✅ Notification System
✅ Reward and Badge System
✅ Schedule Management
✅ Multi-location Support
✅ Article/Content Management
✅ FAQ System
✅ Activity Logging
✅ Soft Delete Pattern

## Views

Pre-built views for reporting:
- `view_customer_balance` - Customer balance summary
- `view_monthly_stats` - Monthly transaction statistics
- `view_waste_statistics` - Waste type statistics

## Stored Procedures

- `sp_process_transaction` - Process transaction and update balances
- `sp_process_withdrawal` - Process withdrawal and deduct balance

## Triggers

- Auto-generate transaction codes
- Auto-generate withdrawal codes
- Auto-generate complaint ticket numbers
- Auto-update user levels based on points

## Backup and Maintenance

### Backup Database
```bash
mysqldump -u root -p ecowastebank > backup_$(date +%Y%m%d).sql
```

### Restore Database
```bash
mysql -u root -p ecowastebank < backup_YYYYMMDD.sql
```

## Troubleshooting

### Error: Access Denied
- Check MySQL username and password in `backend/config/database.php`
- Ensure MySQL service is running

### Error: Table doesn't exist
- Re-import the schema file: `database/ecowastebank.sql`

### Error: Duplicate Entry
- If re-importing data, comment out existing data or use `TRUNCATE` commands in the populate script

## Security Notes

⚠️ **IMPORTANT**: 
- Change default passwords before production deployment
- Update `backend/config/database.php` with secure credentials
- Never commit database credentials to version control
- Use environment variables for sensitive data
- Enable SSL for MySQL connections in production

## Contact

For database issues or questions, contact the system administrator.

---

**Last Updated**: January 5, 2026
**Database Version**: 1.0
**MySQL Version Required**: 5.7 or higher

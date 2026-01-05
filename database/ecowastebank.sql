-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Jan 05, 2026 at 07:23 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `ecowastebank`
--

DELIMITER $$
--
-- Procedures
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_process_transaction` (IN `p_transaction_id` INT)   BEGIN
    DECLARE v_nasabah_id INT;
    DECLARE v_total_amount DECIMAL(15,2);
    DECLARE v_points INT;
    
    -- Get transaction details
    SELECT nasabah_id, total_amount, points_earned
    INTO v_nasabah_id, v_total_amount, v_points
    FROM transactions
    WHERE transaction_id = p_transaction_id;
    
    -- Update user balance and points
    UPDATE users
    SET balance = balance + v_total_amount,
        points = points + v_points
    WHERE user_id = v_nasabah_id;
    
    -- Create notification
    INSERT INTO notifications (user_id, title, message, type)
    VALUES (v_nasabah_id, 'Transaksi Berhasil', 
            CONCAT('Setoran sampah sebesar Rp ', FORMAT(v_total_amount, 0), ' telah masuk ke saldo Anda'),
            'transaction');
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_process_withdrawal` (IN `p_withdrawal_id` INT, IN `p_status` VARCHAR(20), IN `p_approved_by` INT, IN `p_notes` TEXT)   BEGIN
    DECLARE v_user_id INT;
    DECLARE v_amount DECIMAL(15,2);
    
    -- Get withdrawal details
    SELECT user_id, amount
    INTO v_user_id, v_amount
    FROM withdrawals
    WHERE withdrawal_id = p_withdrawal_id;
    
    -- Update withdrawal status
    UPDATE withdrawals
    SET status = p_status,
        approved_by = p_approved_by,
        approval_date = NOW(),
        notes = p_notes
    WHERE withdrawal_id = p_withdrawal_id;
    
    -- If approved, deduct balance
    IF p_status = 'approved' OR p_status = 'completed' THEN
        UPDATE users
        SET balance = balance - v_amount
        WHERE user_id = v_user_id;
        
        -- Create notification
        INSERT INTO notifications (user_id, title, message, type)
        VALUES (v_user_id, 'Penarikan Disetujui', 
                CONCAT('Penarikan sebesar Rp ', FORMAT(v_amount, 0), ' telah disetujui'),
                'withdrawal');
    END IF;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `activity_logs`
--

CREATE TABLE `activity_logs` (
  `log_id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `action` varchar(100) NOT NULL,
  `table_name` varchar(50) DEFAULT NULL,
  `record_id` int(11) DEFAULT NULL,
  `description` text DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `articles`
--

CREATE TABLE `articles` (
  `article_id` int(11) NOT NULL,
  `title` varchar(255) NOT NULL,
  `slug` varchar(255) NOT NULL,
  `content` text NOT NULL,
  `excerpt` text DEFAULT NULL,
  `featured_image` varchar(255) DEFAULT NULL,
  `author_id` int(11) NOT NULL,
  `category` varchar(50) DEFAULT NULL,
  `tags` text DEFAULT NULL,
  `views` int(11) DEFAULT 0,
  `status` enum('draft','published','archived') NOT NULL DEFAULT 'draft',
  `published_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `articles`
--

INSERT INTO `articles` (`article_id`, `title`, `slug`, `content`, `excerpt`, `featured_image`, `author_id`, `category`, `tags`, `views`, `status`, `published_at`, `created_at`, `updated_at`) VALUES
(1, 'Cara Memilah Sampah yang Benar untuk Daur Ulang', 'cara-memilah-sampah-yang-benar', 'Memilah sampah adalah langkah pertama yang penting dalam proses daur ulang. Dengan memilah sampah dengan benar, kita dapat meningkatkan kualitas material daur ulang dan mengurangi kontaminasi.\n\n## Kategori Sampah\n\n### 1. Sampah Plastik\nPisahkan plastik berdasarkan jenisnya: PET, HDPE, PVC, PP. Bersihkan dari sisa makanan.\n\n### 2. Sampah Kertas\nKumpulkan kertas, kardus, dan koran. Pastikan dalam kondisi kering.\n\n### 3. Sampah Logam\nKaleng, aluminium, dan logam lainnya. Pisahkan dari material lain.\n\n### 4. Sampah Kaca\nBotol dan wadah kaca. Pisahkan berdasarkan warna jika memungkinkan.\n\n## Tips Penting\n- Cuci dan keringkan wadah plastik dan kaca\n- Lepaskan label jika memungkinkan\n- Simpan di tempat kering\n- Kumpulkan dalam jumlah yang cukup sebelum disetor', 'Panduan lengkap memilah sampah dengan benar untuk meningkatkan kualitas daur ulang dan nilai jual sampah Anda', NULL, 1, 'Edukasi', 'pemilahan,daur ulang,lingkungan', 1250, 'published', '2026-01-01 01:00:00', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(2, 'Manfaat Bank Sampah bagi Lingkungan dan Ekonomi', 'manfaat-bank-sampah-bagi-lingkungan', 'Bank sampah memberikan manfaat ganda: melindungi lingkungan sekaligus memberikan nilai ekonomi bagi masyarakat.\n\n## Manfaat Lingkungan\n\n1. **Mengurangi Volume Sampah di TPA**: Sampah yang didaur ulang tidak berakhir di tempat pembuangan akhir\n2. **Mengurangi Pencemaran**: Sampah yang dikelola dengan baik mengurangi pencemaran tanah dan air\n3. **Menghemat Sumber Daya**: Daur ulang menghemat penggunaan bahan baku baru\n4. **Mengurangi Emisi Gas Rumah Kaca**: Proses daur ulang menghasilkan emisi lebih rendah\n\n## Manfaat Ekonomi\n\n1. **Penghasilan Tambahan**: Nasabah mendapat uang dari sampah yang disetor\n2. **Menciptakan Lapangan Kerja**: Industri daur ulang membuka peluang kerja\n3. **Menghemat Biaya Pengelolaan Sampah**: Pemerintah menghemat biaya TPA\n4. **Mendorong Ekonomi Sirkular**: Sampah menjadi bahan baku industri\n\n## Dampak Sosial\n\n- Meningkatkan kesadaran lingkungan\n- Membangun kebiasaan hidup bersih\n- Memperkuat komunitas peduli lingkungan', 'Bank sampah bukan hanya soal lingkungan, tapi juga memberikan manfaat ekonomi nyata bagi masyarakat', NULL, 1, 'Edukasi', 'manfaat,ekonomi,lingkungan', 890, 'published', '2026-01-02 02:00:00', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(3, 'Jenis-Jenis Plastik dan Cara Mengidentifikasinya', 'jenis-jenis-plastik-dan-identifikasi', 'Tidak semua plastik diciptakan sama. Mengenali jenis plastik membantu dalam proses daur ulang yang lebih efektif.\n\n## Kode Plastik dan Jenisnya\n\n### PET (Kode 1)\n- **Contoh**: Botol air mineral, botol minuman\n- **Karakteristik**: Transparan, ringan\n- **Harga**: Rp 3,000/kg\n\n### HDPE (Kode 2)\n- **Contoh**: Botol shampo, jerigen\n- **Karakteristik**: Lebih kaku, tidak transparan\n- **Harga**: Rp 2,800/kg\n\n### PVC (Kode 3)\n- **Contoh**: Pipa, kabel\n- **Karakteristik**: Keras, tahan lama\n- **Harga**: Rp 2,200/kg\n\n### PP (Kode 5)\n- **Contoh**: Ember, gelas plastik\n- **Karakteristik**: Tahan panas\n- **Harga**: Rp 2,500/kg\n\n## Cara Mengidentifikasi\n\nCari simbol segitiga dengan angka di dasar kemasan plastik. Angka menunjukkan jenis plastik.', 'Panduan praktis mengenali jenis-jenis plastik untuk memaksimalkan nilai jual sampah plastik Anda', NULL, 1, 'Panduan', 'plastik,identifikasi,daur ulang', 670, 'published', '2026-01-03 03:00:00', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(4, 'Tips Mengoptimalkan Penghasilan dari Bank Sampah', 'tips-mengoptimalkan-penghasilan-bank-sampah', 'Ingin memaksimalkan penghasilan dari bank sampah? Ikuti tips berikut!\n\n## 1. Pilah dengan Teliti\nSampah yang dipilah dengan baik mendapat harga lebih tinggi. Pisahkan berdasarkan jenis dan bersihkan dari kontaminan.\n\n## 2. Kumpulkan dalam Jumlah Banyak\nSetor sampah secara berkala dengan jumlah yang cukup. Ini lebih efisien dan menguntungkan.\n\n## 3. Fokus pada Sampah Bernilai Tinggi\n- Kaleng aluminium: Rp 5,000/kg\n- Tembaga: Rp 75,000/kg\n- Kertas HVS: Rp 3,000/kg\n\n## 4. Jaga Kebersihan Sampah\nSampah bersih dan kering bernilai lebih tinggi. Cuci dan keringkan sebelum disimpan.\n\n## 5. Manfaatkan Program Poin\nKumpulkan poin untuk mendapat reward dan naik level membership.\n\n## 6. Ajak Tetangga dan Keluarga\nSemakin banyak yang berpartisipasi, semakin banyak sampah yang bisa dikumpulkan.\n\n## 7. Ikuti Promo dan Event\nBank sampah sering mengadakan promo dengan harga khusus untuk jenis sampah tertentu.', 'Strategi praktis untuk meningkatkan penghasilan dari menabung sampah di bank sampah', NULL, 1, 'Tips', 'penghasilan,tips,strategi', 1520, 'published', '2026-01-04 04:00:00', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(5, 'Dampak Sampah Plastik terhadap Lingkungan Laut', 'dampak-sampah-plastik-lingkungan-laut', 'Sampah plastik menjadi ancaman serius bagi ekosistem laut dan kehidupan laut.\n\n## Fakta Mengejutkan\n\n- 8 juta ton plastik masuk ke laut setiap tahun\n- 100,000 hewan laut mati karena sampah plastik\n- Plastik butuh 450 tahun untuk terurai\n- Mikroplastik ditemukan di 90% garam laut\n\n## Dampak Langsung\n\n### Terhadap Hewan Laut\n- Tertelan oleh penyu, paus, dan ikan\n- Terjerat jaring dan plastik\n- Kerusakan sistem pencernaan\n\n### Terhadap Ekosistem\n- Merusak terumbu karang\n- Mengganggu rantai makanan\n- Pencemaran mikroplastik\n\n## Apa yang Bisa Kita Lakukan?\n\n1. Kurangi penggunaan plastik sekali pakai\n2. Setor plastik ke bank sampah\n3. Gunakan produk ramah lingkungan\n4. Edukasi keluarga dan komunitas\n\n## Peran Bank Sampah\n\nBank sampah membantu mencegah plastik mencapai laut dengan:\n- Mengumpulkan dan mendaur ulang plastik\n- Mengurangi volume sampah plastik\n- Meningkatkan kesadaran masyarakat', 'Memahami ancaman sampah plastik terhadap laut dan bagaimana kita dapat berkontribusi menguranginya', NULL, 1, 'Lingkungan', 'plastik,laut,pencemaran', 2100, 'published', '2026-01-04 07:00:00', '2026-01-05 16:37:27', '2026-01-05 16:37:27');

-- --------------------------------------------------------

--
-- Table structure for table `complaints`
--

CREATE TABLE `complaints` (
  `complaint_id` int(11) NOT NULL,
  `ticket_number` varchar(50) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `name` varchar(100) NOT NULL,
  `email` varchar(100) NOT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `subject` varchar(255) NOT NULL,
  `message` text NOT NULL,
  `category` enum('complaint','suggestion','question','technical') NOT NULL,
  `priority` enum('low','medium','high','urgent') NOT NULL DEFAULT 'medium',
  `status` enum('open','in_progress','resolved','closed') NOT NULL DEFAULT 'open',
  `assigned_to` int(11) DEFAULT NULL,
  `response` text DEFAULT NULL,
  `resolved_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Triggers `complaints`
--
DELIMITER $$
CREATE TRIGGER `trg_complaint_ticket` BEFORE INSERT ON `complaints` FOR EACH ROW BEGIN
    IF NEW.ticket_number IS NULL OR NEW.ticket_number = '' THEN
        SET NEW.ticket_number = CONCAT('TKT', DATE_FORMAT(NOW(), '%Y%m%d'), LPAD(FLOOR(RAND() * 9999), 4, '0'));
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `faqs`
--

CREATE TABLE `faqs` (
  `faq_id` int(11) NOT NULL,
  `question` text NOT NULL,
  `answer` text NOT NULL,
  `category` varchar(50) DEFAULT NULL,
  `order_position` int(11) DEFAULT 0,
  `views` int(11) DEFAULT 0,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `faqs`
--

INSERT INTO `faqs` (`faq_id`, `question`, `answer`, `category`, `order_position`, `views`, `status`, `created_at`, `updated_at`) VALUES
(1, 'Apa itu Bank Sampah EcoWaste?', 'Bank Sampah EcoWaste adalah sistem pengelolaan sampah yang mengubah sampah menjadi tabungan. Nasabah dapat menyetorkan sampah yang sudah dipilah dan mendapatkan nilai ekonomis dari sampah tersebut.', 'Umum', 1, 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(2, 'Bagaimana cara mendaftar sebagai nasabah?', 'Klik tombol \"Daftar Nasabah\" di halaman utama, isi formulir pendaftaran dengan data diri lengkap, dan tunggu verifikasi dari admin. Setelah disetujui, Anda akan menerima nomor nasabah dan dapat mulai menabung sampah.', 'Pendaftaran', 2, 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(3, 'Jenis sampah apa saja yang diterima?', 'Kami menerima berbagai jenis sampah yang dapat didaur ulang seperti plastik, kertas, logam, kaca, dan elektronik. Pastikan sampah dalam kondisi bersih dan sudah dipilah berdasarkan jenisnya.', 'Sampah', 3, 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(4, 'Bagaimana cara menarik saldo tabungan?', 'Login ke akun Anda, masuk ke menu Penarikan, pilih metode penarikan (tunai/e-wallet/barang), masukkan jumlah yang ingin ditarik, dan tunggu persetujuan dari admin.', 'Penarikan', 4, 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(5, 'Apakah ada minimum setoran sampah?', 'Tidak ada minimum setoran. Namun disarankan minimal 1 kg per jenis sampah untuk efisiensi pencatatan.', 'Setoran', 5, 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(6, 'Berapa lama proses verifikasi penarikan?', 'Proses verifikasi penarikan membutuhkan waktu maksimal 2x24 jam kerja. Anda akan menerima notifikasi melalui email atau WhatsApp setelah penarikan disetujui.', 'Penarikan', 6, 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(7, 'Apakah sampah harus dalam kondisi bersih?', 'Ya, sampah yang disetor harus dalam kondisi bersih dan kering. Sampah yang kotor atau basah akan ditolak karena dapat menurunkan kualitas daur ulang.', 'Sampah', 7, 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(8, 'Bagaimana sistem poin dan level bekerja?', 'Setiap 1 kg sampah yang disetor memberikan 10 poin. Level nasabah akan naik otomatis: Bronze (0-100 poin), Silver (101-500 poin), Gold (501-1000 poin), Platinum (>1000 poin).', 'Umum', 8, 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(9, 'Apakah bisa menarik saldo dalam bentuk barang?', 'Ya, saldo dapat ditukar dengan barang sesuai katalog yang tersedia. Penukaran barang akan diproses setelah mendapat persetujuan admin.', 'Penarikan', 9, 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(10, 'Jam operasional Bank Sampah?', 'Bank Sampah EcoWaste buka Senin-Jumat pukul 08.00-16.00 WIB dan Sabtu pukul 08.00-12.00 WIB. Tutup pada hari Minggu dan libur nasional.', 'Umum', 10, 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27');

-- --------------------------------------------------------

--
-- Table structure for table `locations`
--

CREATE TABLE `locations` (
  `location_id` int(11) NOT NULL,
  `location_name` varchar(200) NOT NULL,
  `address` text NOT NULL,
  `city` varchar(100) DEFAULT NULL,
  `province` varchar(100) DEFAULT NULL,
  `postal_code` varchar(10) DEFAULT NULL,
  `latitude` decimal(10,8) DEFAULT NULL,
  `longitude` decimal(11,8) DEFAULT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `email` varchar(100) DEFAULT NULL,
  `opening_hours` text DEFAULT NULL,
  `is_main` tinyint(1) DEFAULT 0,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `locations`
--

INSERT INTO `locations` (`location_id`, `location_name`, `address`, `city`, `province`, `postal_code`, `latitude`, `longitude`, `phone`, `email`, `opening_hours`, `is_main`, `status`, `created_at`, `updated_at`) VALUES
(1, 'EcoWaste Bank Pusat', 'Jl. Lingkungan Hijau No. 1, Kebayoran Baru', 'Jakarta Selatan', 'DKI Jakarta', '12180', -6.24201000, 106.79719000, '021-7654321', 'pusat@ecowastebank.com', 'Senin-Jumat: 08:00-16:00, Sabtu: 08:00-12:00', 1, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(2, 'EcoWaste Bank Jakarta Barat', 'Jl. Raya Meruya No. 25, Meruya Utara', 'Jakarta Barat', 'DKI Jakarta', '11620', -6.19398000, 106.73458000, '021-5834567', 'jakbar@ecowastebank.com', 'Senin-Jumat: 08:00-16:00, Sabtu: 08:00-12:00', 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(3, 'EcoWaste Bank Tangerang', 'Jl. BSD Raya No. 50, BSD City', 'Tangerang Selatan', 'Banten', '15320', -6.30210000, 106.65182000, '021-5373456', 'tangerang@ecowastebank.com', 'Senin-Jumat: 08:00-16:00, Sabtu: 08:00-12:00', 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(4, 'EcoWaste Bank Bekasi', 'Jl. Cut Mutia No. 88, Margahayu', 'Bekasi', 'Jawa Barat', '17113', -6.23827000, 107.00139000, '021-8834512', 'bekasi@ecowastebank.com', 'Senin-Jumat: 08:00-16:00, Sabtu: 08:00-12:00', 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(5, 'EcoWaste Bank Depok', 'Jl. Margonda Raya No. 100, Pancoran Mas', 'Depok', 'Jawa Barat', '16431', -6.36873000, 106.83012000, '021-7762345', 'depok@ecowastebank.com', 'Senin-Jumat: 08:00-16:00, Sabtu: 08:00-12:00', 0, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27');

-- --------------------------------------------------------

--
-- Table structure for table `notifications`
--

CREATE TABLE `notifications` (
  `notification_id` int(11) NOT NULL,
  `user_id` int(11) NOT NULL,
  `title` varchar(200) NOT NULL,
  `message` text NOT NULL,
  `type` enum('transaction','withdrawal','system','reward','announcement') NOT NULL,
  `is_read` tinyint(1) DEFAULT 0,
  `link` varchar(255) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `read_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `notifications`
--

INSERT INTO `notifications` (`notification_id`, `user_id`, `title`, `message`, `type`, `is_read`, `link`, `created_at`, `read_at`) VALUES
(1, 4, 'Setoran Berhasil', 'Setoran sampah sebesar 5.50 kg telah berhasil dicatat. Saldo Anda: Rp 125,000', 'transaction', 1, NULL, '2026-01-02 02:15:00', NULL),
(2, 4, 'Penarikan Disetujui', 'Penarikan dana sebesar Rp 50,000 telah disetujui dan diproses', 'withdrawal', 1, NULL, '2026-01-03 07:30:00', NULL),
(3, 5, 'Setoran Berhasil', 'Setoran sampah sebesar 12.30 kg telah berhasil dicatat. Saldo Anda: Rp 280,000', 'transaction', 1, NULL, '2026-01-02 03:30:00', NULL),
(4, 5, 'Penarikan Disetujui', 'Penarikan dana sebesar Rp 100,000 telah disetujui', 'withdrawal', 1, NULL, '2026-01-03 08:00:00', NULL),
(5, 6, 'Selamat! Level Naik', 'Selamat! Anda naik ke level Platinum dengan total 1200 poin', 'reward', 0, NULL, '2026-01-04 03:45:00', NULL),
(6, 7, 'Penarikan Diproses', 'Penarikan dana Anda sedang diproses. Mohon tunggu konfirmasi', 'withdrawal', 0, NULL, '2026-01-04 03:30:00', NULL),
(7, 8, 'Setoran Berhasil', 'Setoran sampah sebesar 28.00 kg telah berhasil dicatat. Saldo Anda: Rp 540,000', 'transaction', 0, NULL, '2026-01-04 07:20:00', NULL),
(8, 9, 'Pengumuman Sistem', 'Jadwal operasional akan berubah pada tanggal 15 Januari 2026', 'announcement', 0, NULL, '2026-01-04 01:00:00', NULL),
(9, 10, 'Setoran Berhasil', 'Setoran sampah sebesar 18.00 kg telah berhasil dicatat. Saldo Anda: Rp 215,000', 'transaction', 0, NULL, '2026-01-03 02:45:00', NULL),
(10, 4, 'Setoran Berhasil', 'Setoran sampah sebesar 5.50 kg telah berhasil dicatat. Saldo Anda: Rp 125,000', 'transaction', 1, NULL, '2026-01-02 02:15:00', NULL),
(11, 4, 'Penarikan Disetujui', 'Penarikan dana sebesar Rp 50,000 telah disetujui dan diproses', 'withdrawal', 1, NULL, '2026-01-03 07:30:00', NULL),
(12, 5, 'Setoran Berhasil', 'Setoran sampah sebesar 12.30 kg telah berhasil dicatat. Saldo Anda: Rp 280,000', 'transaction', 1, NULL, '2026-01-02 03:30:00', NULL),
(13, 5, 'Penarikan Disetujui', 'Penarikan dana sebesar Rp 100,000 telah disetujui', 'withdrawal', 1, NULL, '2026-01-03 08:00:00', NULL),
(14, 6, 'Selamat! Level Naik', 'Selamat! Anda naik ke level Platinum dengan total 1200 poin', 'reward', 0, NULL, '2026-01-04 03:45:00', NULL),
(15, 7, 'Penarikan Diproses', 'Penarikan dana Anda sedang diproses. Mohon tunggu konfirmasi', 'withdrawal', 0, NULL, '2026-01-04 03:30:00', NULL),
(16, 8, 'Setoran Berhasil', 'Setoran sampah sebesar 28.00 kg telah berhasil dicatat. Saldo Anda: Rp 540,000', 'transaction', 0, NULL, '2026-01-04 07:20:00', NULL),
(17, 9, 'Pengumuman Sistem', 'Jadwal operasional akan berubah pada tanggal 15 Januari 2026', 'announcement', 0, NULL, '2026-01-04 01:00:00', NULL),
(18, 10, 'Setoran Berhasil', 'Setoran sampah sebesar 18.00 kg telah berhasil dicatat. Saldo Anda: Rp 215,000', 'transaction', 0, NULL, '2026-01-03 02:45:00', NULL),
(19, 27, 'Selamat Datang!', 'Terima kasih telah bergabung dengan EcoWaste Bank', 'system', 0, NULL, '2026-01-05 17:01:51', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `rewards`
--

CREATE TABLE `rewards` (
  `reward_id` int(11) NOT NULL,
  `reward_name` varchar(100) NOT NULL,
  `reward_code` varchar(50) NOT NULL,
  `description` text DEFAULT NULL,
  `points_required` int(11) NOT NULL,
  `badge_image` varchar(255) DEFAULT NULL,
  `reward_type` enum('badge','discount','voucher','gift') NOT NULL,
  `value` decimal(10,2) DEFAULT NULL,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `rewards`
--

INSERT INTO `rewards` (`reward_id`, `reward_name`, `reward_code`, `description`, `points_required`, `badge_image`, `reward_type`, `value`, `status`, `created_at`, `updated_at`) VALUES
(1, 'Bronze Member', 'BADGE-BRONZE', 'Badge untuk nasabah dengan poin 0-100', 0, NULL, 'badge', 0.00, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(2, 'Silver Member', 'BADGE-SILVER', 'Badge untuk nasabah dengan poin 101-500', 100, NULL, 'badge', 0.00, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(3, 'Gold Member', 'BADGE-GOLD', 'Badge untuk nasabah dengan poin 501-1000', 500, NULL, 'badge', 0.00, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(4, 'Platinum Member', 'BADGE-PLATINUM', 'Badge untuk nasabah dengan poin >1000', 1000, NULL, 'badge', 0.00, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(5, 'Diskon 10%', 'DISC-10', 'Diskon 10% untuk penukaran barang', 200, NULL, 'discount', 10.00, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27');

-- --------------------------------------------------------

--
-- Table structure for table `schedules`
--

CREATE TABLE `schedules` (
  `schedule_id` int(11) NOT NULL,
  `schedule_type` enum('operational','pickup') NOT NULL,
  `title` varchar(200) NOT NULL,
  `description` text DEFAULT NULL,
  `day_of_week` enum('monday','tuesday','wednesday','thursday','friday','saturday','sunday') DEFAULT NULL,
  `start_time` time DEFAULT NULL,
  `end_time` time DEFAULT NULL,
  `location` text DEFAULT NULL,
  `area` varchar(100) DEFAULT NULL,
  `assigned_to` int(11) DEFAULT NULL,
  `status` enum('active','inactive','cancelled') NOT NULL DEFAULT 'active',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `schedules`
--

INSERT INTO `schedules` (`schedule_id`, `schedule_type`, `title`, `description`, `day_of_week`, `start_time`, `end_time`, `location`, `area`, `assigned_to`, `status`, `created_at`, `updated_at`) VALUES
(1, 'operational', 'Jam Operasional Reguler', 'Operasional Bank Sampah untuk transaksi nasabah', 'monday', '08:00:00', '16:00:00', 'Semua Lokasi', 'All', NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(2, 'operational', 'Jam Operasional Reguler', 'Operasional Bank Sampah untuk transaksi nasabah', 'tuesday', '08:00:00', '16:00:00', 'Semua Lokasi', 'All', NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(3, 'operational', 'Jam Operasional Reguler', 'Operasional Bank Sampah untuk transaksi nasabah', 'wednesday', '08:00:00', '16:00:00', 'Semua Lokasi', 'All', NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(4, 'operational', 'Jam Operasional Reguler', 'Operasional Bank Sampah untuk transaksi nasabah', 'thursday', '08:00:00', '16:00:00', 'Semua Lokasi', 'All', NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(5, 'operational', 'Jam Operasional Reguler', 'Operasional Bank Sampah untuk transaksi nasabah', 'friday', '08:00:00', '16:00:00', 'Semua Lokasi', 'All', NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(6, 'operational', 'Jam Operasional Sabtu', 'Operasional Bank Sampah untuk transaksi nasabah', 'saturday', '08:00:00', '12:00:00', 'Semua Lokasi', 'All', NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(7, 'pickup', 'Pickup Jakarta Selatan', 'Layanan pickup sampah untuk wilayah Jakarta Selatan', 'monday', '09:00:00', '15:00:00', 'Jakarta Selatan', 'Jakarta Selatan', 2, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(8, 'pickup', 'Pickup Jakarta Barat', 'Layanan pickup sampah untuk wilayah Jakarta Barat', 'tuesday', '09:00:00', '15:00:00', 'Jakarta Barat', 'Jakarta Barat', 3, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(9, 'pickup', 'Pickup Tangerang', 'Layanan pickup sampah untuk wilayah Tangerang', 'wednesday', '09:00:00', '15:00:00', 'Tangerang', 'Tangerang', 2, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(10, 'pickup', 'Pickup Bekasi', 'Layanan pickup sampah untuk wilayah Bekasi', 'thursday', '09:00:00', '15:00:00', 'Bekasi', 'Bekasi', 3, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(11, 'pickup', 'Pickup Depok', 'Layanan pickup sampah untuk wilayah Depok', 'friday', '09:00:00', '15:00:00', 'Depok', 'Depok', 2, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27');

-- --------------------------------------------------------

--
-- Table structure for table `system_settings`
--

CREATE TABLE `system_settings` (
  `setting_id` int(11) NOT NULL,
  `setting_key` varchar(100) NOT NULL,
  `setting_value` text DEFAULT NULL,
  `setting_type` varchar(50) DEFAULT NULL,
  `description` text DEFAULT NULL,
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `system_settings`
--

INSERT INTO `system_settings` (`setting_id`, `setting_key`, `setting_value`, `setting_type`, `description`, `updated_at`, `updated_by`) VALUES
(1, 'site_name', 'EcoWaste Bank', 'string', 'Nama website', '2026-01-05 16:37:27', NULL),
(2, 'site_tagline', 'Ubah Sampahmu Jadi Rupiah', 'string', 'Tagline website', '2026-01-05 16:37:27', NULL),
(3, 'contact_email', 'info@ecowastebank.com', 'string', 'Email kontak', '2026-01-05 16:37:27', NULL),
(4, 'contact_phone', '0812-3456-7890', 'string', 'Nomor telepon kontak', '2026-01-05 16:37:27', NULL),
(5, 'contact_whatsapp', '6281234567890', 'string', 'Nomor WhatsApp', '2026-01-05 16:37:27', NULL),
(6, 'min_withdrawal', '50000', 'number', 'Minimum penarikan saldo (Rp)', '2026-01-05 16:37:27', NULL),
(7, 'points_per_kg', '10', 'number', 'Poin per kg sampah', '2026-01-05 16:37:27', NULL),
(8, 'maintenance_mode', 'false', 'boolean', 'Mode maintenance', '2026-01-05 16:37:27', NULL),
(9, 'dark_mode_enabled', 'true', 'boolean', 'Enable dark mode feature', '2026-01-05 16:37:27', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `transactions`
--

CREATE TABLE `transactions` (
  `transaction_id` int(11) NOT NULL,
  `transaction_code` varchar(50) NOT NULL,
  `nasabah_id` int(11) NOT NULL,
  `petugas_id` int(11) NOT NULL,
  `transaction_date` timestamp NOT NULL DEFAULT current_timestamp(),
  `total_weight` decimal(10,2) NOT NULL,
  `total_amount` decimal(15,2) NOT NULL,
  `points_earned` int(11) DEFAULT 0,
  `notes` text DEFAULT NULL,
  `status` enum('pending','completed','cancelled') NOT NULL DEFAULT 'completed',
  `receipt_number` varchar(50) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `transactions`
--

INSERT INTO `transactions` (`transaction_id`, `transaction_code`, `nasabah_id`, `petugas_id`, `transaction_date`, `total_weight`, `total_amount`, `points_earned`, `notes`, `status`, `receipt_number`, `created_at`, `updated_at`) VALUES
(1, 'TRX-2026010001', 4, 2, '2026-01-02 02:15:00', 5.50, 15000.00, 55, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(2, 'TRX-2026010002', 5, 2, '2026-01-02 03:30:00', 12.30, 35500.00, 123, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(3, 'TRX-2026010003', 6, 3, '2026-01-02 04:45:00', 25.00, 75000.00, 250, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(4, 'TRX-2026010004', 7, 2, '2026-01-02 06:20:00', 8.75, 22500.00, 88, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(5, 'TRX-2026010005', 8, 3, '2026-01-02 07:50:00', 15.50, 48000.00, 155, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(6, 'TRX-2026010006', 9, 2, '2026-01-03 01:30:00', 3.20, 9500.00, 32, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(7, 'TRX-2026010007', 10, 3, '2026-01-03 02:45:00', 18.00, 54000.00, 180, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(8, 'TRX-2026010008', 11, 2, '2026-01-03 04:00:00', 30.00, 95000.00, 300, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(9, 'TRX-2026010009', 12, 3, '2026-01-03 06:15:00', 7.50, 21000.00, 75, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(10, 'TRX-2026010010', 13, 2, '2026-01-03 08:30:00', 10.25, 32500.00, 103, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(11, 'TRX-2026010011', 4, 3, '2026-01-04 01:00:00', 6.80, 19500.00, 68, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(12, 'TRX-2026010012', 5, 2, '2026-01-04 02:30:00', 22.50, 68000.00, 225, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(13, 'TRX-2026010013', 6, 3, '2026-01-04 03:45:00', 40.00, 125000.00, 400, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(14, 'TRX-2026010014', 7, 2, '2026-01-04 06:00:00', 11.30, 31500.00, 113, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(15, 'TRX-2026010015', 8, 3, '2026-01-04 07:20:00', 28.00, 88000.00, 280, NULL, 'completed', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(23, 'TRX202601063027', 4, 2, '2026-01-05 18:02:59', 3.00, 135000.00, 0, 'asd', 'completed', NULL, '2026-01-05 18:02:59', '2026-01-05 18:02:59'),
(24, 'TRX202601060242', 4, 2, '2026-01-05 18:03:18', 43.00, 1935000.00, 0, 'asdasd', 'completed', NULL, '2026-01-05 18:03:18', '2026-01-05 18:03:18');

--
-- Triggers `transactions`
--
DELIMITER $$
CREATE TRIGGER `trg_transaction_code` BEFORE INSERT ON `transactions` FOR EACH ROW BEGIN
    IF NEW.transaction_code IS NULL OR NEW.transaction_code = '' THEN
        SET NEW.transaction_code = CONCAT('TRX', DATE_FORMAT(NOW(), '%Y%m%d'), LPAD(FLOOR(RAND() * 9999), 4, '0'));
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `transaction_details`
--

CREATE TABLE `transaction_details` (
  `detail_id` int(11) NOT NULL,
  `transaction_id` int(11) NOT NULL,
  `waste_type_id` int(11) NOT NULL,
  `weight` decimal(10,2) NOT NULL,
  `price_per_unit` decimal(10,2) NOT NULL,
  `subtotal` decimal(15,2) NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `transaction_details`
--

INSERT INTO `transaction_details` (`detail_id`, `transaction_id`, `waste_type_id`, `weight`, `price_per_unit`, `subtotal`, `created_at`) VALUES
(1, 1, 1, 3.00, 3000.00, 9000.00, '2026-01-05 16:37:27'),
(2, 1, 7, 2.50, 2400.00, 6000.00, '2026-01-05 16:37:27'),
(3, 2, 2, 5.00, 2500.00, 12500.00, '2026-01-05 16:37:27'),
(4, 2, 6, 4.30, 2000.00, 8600.00, '2026-01-05 16:37:27'),
(5, 2, 9, 3.00, 2500.00, 7500.00, '2026-01-05 16:37:27'),
(6, 3, 11, 15.00, 5000.00, 75000.00, '2026-01-05 16:37:27'),
(7, 4, 3, 4.25, 1500.00, 6375.00, '2026-01-05 16:37:27'),
(8, 4, 8, 4.50, 3000.00, 13500.00, '2026-01-05 16:37:27'),
(9, 5, 1, 8.50, 3000.00, 25500.00, '2026-01-05 16:37:27'),
(10, 5, 7, 7.00, 2500.00, 17500.00, '2026-01-05 16:37:27'),
(11, 6, 6, 3.20, 2000.00, 6400.00, '2026-01-05 16:37:27'),
(12, 7, 2, 10.00, 2500.00, 25000.00, '2026-01-05 16:37:27'),
(13, 7, 8, 8.00, 3000.00, 24000.00, '2026-01-05 16:37:27'),
(14, 8, 11, 20.00, 5000.00, 100000.00, '2026-01-05 16:37:27'),
(15, 8, 12, 10.00, 3500.00, 35000.00, '2026-01-05 16:37:27'),
(16, 9, 1, 5.50, 3000.00, 16500.00, '2026-01-05 16:37:27'),
(17, 9, 3, 2.00, 1500.00, 3000.00, '2026-01-05 16:37:27'),
(18, 10, 7, 7.25, 2500.00, 18125.00, '2026-01-05 16:37:27'),
(19, 10, 9, 3.00, 2500.00, 7500.00, '2026-01-05 16:37:27'),
(20, 11, 1, 6.80, 3000.00, 20400.00, '2026-01-05 16:37:27'),
(21, 12, 2, 12.50, 2500.00, 31250.00, '2026-01-05 16:37:27'),
(22, 12, 6, 10.00, 2000.00, 20000.00, '2026-01-05 16:37:27'),
(23, 13, 11, 25.00, 5000.00, 125000.00, '2026-01-05 16:37:27'),
(24, 13, 12, 15.00, 3500.00, 52500.00, '2026-01-05 16:37:27'),
(25, 14, 8, 8.30, 3000.00, 24900.00, '2026-01-05 16:37:27'),
(26, 14, 3, 3.00, 1500.00, 4500.00, '2026-01-05 16:37:27'),
(27, 15, 1, 15.00, 3000.00, 45000.00, '2026-01-05 16:37:27'),
(28, 15, 2, 13.00, 2500.00, 32500.00, '2026-01-05 16:37:27'),
(29, 1, 1, 3.00, 3000.00, 9000.00, '2026-01-05 16:37:35'),
(30, 1, 7, 2.50, 2400.00, 6000.00, '2026-01-05 16:37:35'),
(31, 2, 2, 5.00, 2500.00, 12500.00, '2026-01-05 16:37:35'),
(32, 2, 6, 4.30, 2000.00, 8600.00, '2026-01-05 16:37:35'),
(33, 2, 9, 3.00, 2500.00, 7500.00, '2026-01-05 16:37:35'),
(34, 3, 11, 15.00, 5000.00, 75000.00, '2026-01-05 16:37:35'),
(35, 4, 3, 4.25, 1500.00, 6375.00, '2026-01-05 16:37:35'),
(36, 4, 8, 4.50, 3000.00, 13500.00, '2026-01-05 16:37:35'),
(37, 5, 1, 8.50, 3000.00, 25500.00, '2026-01-05 16:37:35'),
(38, 5, 7, 7.00, 2500.00, 17500.00, '2026-01-05 16:37:35'),
(39, 6, 6, 3.20, 2000.00, 6400.00, '2026-01-05 16:37:35'),
(40, 7, 2, 10.00, 2500.00, 25000.00, '2026-01-05 16:37:35'),
(41, 7, 8, 8.00, 3000.00, 24000.00, '2026-01-05 16:37:35'),
(42, 8, 11, 20.00, 5000.00, 100000.00, '2026-01-05 16:37:35'),
(43, 8, 12, 10.00, 3500.00, 35000.00, '2026-01-05 16:37:35'),
(44, 9, 1, 5.50, 3000.00, 16500.00, '2026-01-05 16:37:35'),
(45, 9, 3, 2.00, 1500.00, 3000.00, '2026-01-05 16:37:35'),
(46, 10, 7, 7.25, 2500.00, 18125.00, '2026-01-05 16:37:35'),
(47, 10, 9, 3.00, 2500.00, 7500.00, '2026-01-05 16:37:35'),
(48, 11, 1, 6.80, 3000.00, 20400.00, '2026-01-05 16:37:35'),
(49, 12, 2, 12.50, 2500.00, 31250.00, '2026-01-05 16:37:35'),
(50, 12, 6, 10.00, 2000.00, 20000.00, '2026-01-05 16:37:35'),
(51, 13, 11, 25.00, 5000.00, 125000.00, '2026-01-05 16:37:35'),
(52, 13, 12, 15.00, 3500.00, 52500.00, '2026-01-05 16:37:35'),
(53, 14, 8, 8.30, 3000.00, 24900.00, '2026-01-05 16:37:35'),
(54, 14, 3, 3.00, 1500.00, 4500.00, '2026-01-05 16:37:35'),
(55, 15, 1, 15.00, 3000.00, 45000.00, '2026-01-05 16:37:35'),
(56, 15, 2, 13.00, 2500.00, 32500.00, '2026-01-05 16:37:35'),
(60, 23, 14, 3.00, 45000.00, 135000.00, '2026-01-05 18:02:59'),
(61, 24, 14, 43.00, 45000.00, 1935000.00, '2026-01-05 18:03:18');

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `user_id` int(11) NOT NULL,
  `username` varchar(50) NOT NULL,
  `email` varchar(100) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `full_name` varchar(100) NOT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `address` text DEFAULT NULL,
  `role` enum('nasabah','petugas','admin') NOT NULL DEFAULT 'nasabah',
  `status` enum('active','inactive','suspended') NOT NULL DEFAULT 'active',
  `profile_photo` varchar(255) DEFAULT NULL,
  `qr_code` varchar(255) DEFAULT NULL,
  `points` int(11) DEFAULT 0,
  `level` varchar(20) DEFAULT 'Bronze',
  `balance` decimal(15,2) DEFAULT 0.00,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `last_login` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`user_id`, `username`, `email`, `password_hash`, `full_name`, `phone`, `address`, `role`, `status`, `profile_photo`, `qr_code`, `points`, `level`, `balance`, `created_at`, `updated_at`, `last_login`) VALUES
(1, 'admin', 'admin@ecowastebank.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'System Administrator', '081234567890', 'Jl. Lingkungan Hijau No. 1, Jakarta', 'admin', 'active', NULL, NULL, 0, 'Admin', 0.00, '2026-01-05 16:37:27', '2026-01-05 18:17:46', '2026-01-05 18:17:46'),
(2, 'petugas1', 'petugas1@ecowastebank.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Budi Santoso', '081234567891', 'Jl. Melati No. 15, Jakarta', 'petugas', 'active', NULL, NULL, 0, 'Officer', 0.00, '2026-01-05 16:37:27', '2026-01-05 17:55:10', '2026-01-05 17:55:10'),
(3, 'petugas2', 'petugas2@ecowastebank.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Siti Nurhaliza', '081234567892', 'Jl. Mawar No. 20, Jakarta', 'petugas', 'active', NULL, NULL, 0, 'Officer', 0.00, '2026-01-05 16:37:27', '2026-01-05 17:21:44', NULL),
(4, 'nasabah1', 'nasabah1@email.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Ahmad Fauzi', '081234567893', 'Jl. Kenanga No. 5, Jakarta Selatan', 'nasabah', 'active', NULL, NULL, 2320, 'Platinum', 2195000.00, '2026-01-05 16:37:27', '2026-01-05 18:03:18', '2026-01-05 17:50:24'),
(5, 'nasabah2', 'nasabah2@email.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Dewi Lestari', '081234567894', 'Jl. Anggrek No. 12, Jakarta Barat', 'nasabah', 'active', NULL, NULL, 580, 'Gold', 280000.00, '2026-01-05 16:37:27', '2026-01-05 17:21:44', NULL),
(6, 'nasabah3', 'nasabah3@email.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Rizki Ramadhan', '081234567895', 'Jl. Dahlia No. 8, Jakarta Timur', 'nasabah', 'active', NULL, NULL, 1200, 'Platinum', 450000.00, '2026-01-05 16:37:27', '2026-01-05 17:21:44', NULL),
(7, 'nasabah4', 'nasabah4@email.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Linda Permata', '081234567896', 'Jl. Teratai No. 3, Jakarta Utara', 'nasabah', 'active', NULL, NULL, 180, 'Silver', 95000.00, '2026-01-05 16:37:27', '2026-01-05 17:21:44', NULL),
(8, 'nasabah5', 'nasabah5@email.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Andi Wijaya', '081234567897', 'Jl. Cempaka No. 7, Jakarta Pusat', 'nasabah', 'active', NULL, NULL, 90, 'Bronze', 65000.00, '2026-01-05 16:37:27', '2026-01-05 17:21:44', NULL),
(9, 'nasabah6', 'nasabah6@email.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Maya Sari', '081234567898', 'Jl. Flamboyan No. 18, Tangerang', 'nasabah', 'active', NULL, NULL, 750, 'Gold', 320000.00, '2026-01-05 16:37:27', '2026-01-05 17:21:44', NULL),
(10, 'nasabah7', 'nasabah7@email.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Eko Prasetyo', '081234567899', 'Jl. Bougenville No. 25, Bekasi', 'nasabah', 'active', NULL, NULL, 420, 'Silver', 180000.00, '2026-01-05 16:37:27', '2026-01-05 17:21:44', NULL),
(11, 'nasabah8', 'nasabah8@email.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Fitri Handayani', '081234567800', 'Jl. Sakura No. 11, Depok', 'nasabah', 'active', NULL, NULL, 1500, 'Platinum', 540000.00, '2026-01-05 16:37:27', '2026-01-05 17:21:44', NULL),
(12, 'nasabah9', 'nasabah9@email.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Hendra Gunawan', '081234567801', 'Jl. Tulip No. 6, Bogor', 'nasabah', 'active', NULL, NULL, 55, 'Bronze', 42000.00, '2026-01-05 16:37:27', '2026-01-05 17:21:44', NULL),
(13, 'nasabah10', 'nasabah10@email.com', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'Indah Puspita', '081234567802', 'Jl. Lily No. 14, Jakarta Selatan', 'nasabah', 'active', NULL, NULL, 510, 'Gold', 215000.00, '2026-01-05 16:37:27', '2026-01-05 17:21:44', NULL),
(27, 'asdasd', 'asdasd@maildrop.cc', '$2y$10$eaasiAvHlS4NB2CvA8RiqODw170PiWh9wjQ6gpngtBCU7Smhi7QeG', 'asdasd', '123213123213', 'asdasd', 'nasabah', 'active', NULL, 'QR182C9B88E3', 0, 'Bronze', 0.00, '2026-01-05 17:01:51', '2026-01-05 17:21:44', NULL);

--
-- Triggers `users`
--
DELIMITER $$
CREATE TRIGGER `trg_update_user_level` BEFORE UPDATE ON `users` FOR EACH ROW BEGIN
    IF NEW.points != OLD.points THEN
        IF NEW.points >= 1000 THEN
            SET NEW.level = 'Platinum';
        ELSEIF NEW.points >= 500 THEN
            SET NEW.level = 'Gold';
        ELSEIF NEW.points >= 100 THEN
            SET NEW.level = 'Silver';
        ELSE
            SET NEW.level = 'Bronze';
        END IF;
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `user_rewards`
--

CREATE TABLE `user_rewards` (
  `user_reward_id` int(11) NOT NULL,
  `user_id` int(11) NOT NULL,
  `reward_id` int(11) NOT NULL,
  `earned_date` timestamp NOT NULL DEFAULT current_timestamp(),
  `is_claimed` tinyint(1) DEFAULT 0,
  `claimed_date` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Stand-in structure for view `view_customer_balance`
-- (See below for the actual view)
--
CREATE TABLE `view_customer_balance` (
`user_id` int(11)
,`username` varchar(50)
,`full_name` varchar(100)
,`balance` decimal(15,2)
,`points` int(11)
,`level` varchar(20)
,`total_transactions` bigint(21)
,`total_waste_kg` decimal(32,2)
,`total_earned` decimal(37,2)
);

-- --------------------------------------------------------

--
-- Stand-in structure for view `view_monthly_stats`
-- (See below for the actual view)
--
CREATE TABLE `view_monthly_stats` (
`month` varchar(7)
,`total_transactions` bigint(21)
,`active_customers` bigint(21)
,`total_weight_kg` decimal(32,2)
,`total_amount_rp` decimal(37,2)
);

-- --------------------------------------------------------

--
-- Stand-in structure for view `view_waste_statistics`
-- (See below for the actual view)
--
CREATE TABLE `view_waste_statistics` (
`category_name` varchar(50)
,`waste_name` varchar(100)
,`transaction_count` bigint(21)
,`total_weight` decimal(32,2)
,`avg_price` decimal(14,6)
,`total_value` decimal(37,2)
);

-- --------------------------------------------------------

--
-- Table structure for table `waste_categories`
--

CREATE TABLE `waste_categories` (
  `category_id` int(11) NOT NULL,
  `category_name` varchar(50) NOT NULL,
  `category_code` varchar(20) NOT NULL,
  `description` text DEFAULT NULL,
  `icon` varchar(100) DEFAULT NULL,
  `color` varchar(20) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `waste_categories`
--

INSERT INTO `waste_categories` (`category_id`, `category_name`, `category_code`, `description`, `icon`, `color`, `created_at`, `updated_at`) VALUES
(1, 'Plastik', 'PLT', 'Sampah plastik seperti botol, kantong, dan kemasan', 'bottle', '#3B82F6', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(2, 'Kertas', 'KRT', 'Sampah kertas seperti koran, majalah, dan kardus', 'file-text', '#10B981', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(3, 'Logam', 'LGM', 'Sampah logam seperti kaleng, besi, dan aluminium', 'package', '#F59E0B', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(4, 'Kaca', 'KCA', 'Sampah kaca seperti botol dan pecahan kaca', 'droplet', '#06B6D4', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(5, 'Elektronik', 'ELK', 'Sampah elektronik seperti baterai dan komponen elektronik', 'cpu', '#8B5CF6', '2026-01-05 16:37:27', '2026-01-05 16:37:27');

-- --------------------------------------------------------

--
-- Table structure for table `waste_types`
--

CREATE TABLE `waste_types` (
  `waste_type_id` int(11) NOT NULL,
  `category_id` int(11) NOT NULL,
  `waste_name` varchar(100) NOT NULL,
  `waste_code` varchar(20) NOT NULL,
  `description` text DEFAULT NULL,
  `unit` enum('kg','pcs','liter') NOT NULL DEFAULT 'kg',
  `price_per_unit` decimal(10,2) NOT NULL,
  `image` varchar(255) DEFAULT NULL,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `waste_types`
--

INSERT INTO `waste_types` (`waste_type_id`, `category_id`, `waste_name`, `waste_code`, `description`, `unit`, `price_per_unit`, `image`, `status`, `created_at`, `updated_at`) VALUES
(1, 1, 'Botol Plastik PET', 'PLT-001', 'Botol plastik bening (air mineral, minuman)', 'kg', 3000.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(2, 1, 'Plastik PP', 'PLT-002', 'Plastik polypropylene (ember, gelas plastik)', 'kg', 2500.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(3, 1, 'Kantong Plastik', 'PLT-003', 'Kantong plastik kresek', 'kg', 1500.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(4, 1, 'Plastik HDPE', 'PLT-004', 'Plastik High Density Polyethylene (jerigen, drum)', 'kg', 2800.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(5, 1, 'Plastik PVC', 'PLT-005', 'Plastik Polyvinyl Chloride (pipa, kabel)', 'kg', 2200.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(6, 2, 'Koran Bekas', 'KRT-001', 'Koran dan majalah bekas', 'kg', 2000.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(7, 2, 'Kardus', 'KRT-002', 'Kardus dan karton bekas', 'kg', 2500.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(8, 2, 'Kertas HVS', 'KRT-003', 'Kertas putih bekas', 'kg', 3000.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(9, 2, 'Buku Bekas', 'KRT-004', 'Buku dan arsip bekas', 'kg', 1800.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(10, 2, 'Duplex', 'KRT-005', 'Kertas duplex (kemasan makanan)', 'kg', 1500.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(11, 3, 'Kaleng Aluminium', 'LGM-001', 'Kaleng minuman aluminium', 'kg', 5000.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(12, 3, 'Besi/Logam Campur', 'LGM-002', 'Besi dan logam campur', 'kg', 3500.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(13, 3, 'Tembaga', 'LGM-003', 'Tembaga murni dan kabel tembaga', 'kg', 75000.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(14, 3, 'Kuningan', 'LGM-004', 'Kuningan bekas', 'kg', 45000.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(15, 3, 'Seng', 'LGM-005', 'Seng dan atap seng bekas', 'kg', 4000.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(16, 4, 'Botol Kaca Bening', 'KCA-001', 'Botol kaca bening', 'kg', 1000.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(17, 4, 'Botol Kaca Warna', 'KCA-002', 'Botol kaca berwarna', 'kg', 800.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(18, 4, 'Pecahan Kaca', 'KCA-003', 'Pecahan kaca bersih', 'kg', 500.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(19, 5, 'Baterai Bekas', 'ELK-001', 'Baterai kering bekas (AA, AAA, dll)', 'pcs', 500.00, NULL, 'inactive', '2026-01-05 16:37:27', '2026-01-05 18:06:25'),
(20, 5, 'Kabel Listrik', 'ELK-002', 'Kabel listrik bekas', 'kg', 8000.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(21, 5, 'Komponen Elektronik', 'ELK-003', 'Komponen elektronik bekas (PCB, IC, dll)', 'kg', 12000.00, NULL, 'active', '2026-01-05 16:37:27', '2026-01-05 16:37:27'),
(22, 2, 'Perasaan', 'KER-500', NULL, 'kg', 10.00, NULL, 'inactive', '2026-01-05 18:22:28', '2026-01-05 18:22:37');

-- --------------------------------------------------------

--
-- Table structure for table `withdrawals`
--

CREATE TABLE `withdrawals` (
  `withdrawal_id` int(11) NOT NULL,
  `withdrawal_code` varchar(50) NOT NULL,
  `user_id` int(11) NOT NULL,
  `amount` decimal(15,2) NOT NULL,
  `withdrawal_method` enum('cash','e-wallet','goods') NOT NULL,
  `e_wallet_type` varchar(50) DEFAULT NULL,
  `e_wallet_number` varchar(50) DEFAULT NULL,
  `goods_description` text DEFAULT NULL,
  `request_date` timestamp NOT NULL DEFAULT current_timestamp(),
  `approval_date` timestamp NULL DEFAULT NULL,
  `approved_by` int(11) DEFAULT NULL,
  `status` enum('pending','approved','rejected','completed') NOT NULL DEFAULT 'pending',
  `notes` text DEFAULT NULL,
  `rejection_reason` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `withdrawals`
--

INSERT INTO `withdrawals` (`withdrawal_id`, `withdrawal_code`, `user_id`, `amount`, `withdrawal_method`, `e_wallet_type`, `e_wallet_number`, `goods_description`, `request_date`, `approval_date`, `approved_by`, `status`, `notes`, `rejection_reason`, `created_at`, `updated_at`) VALUES
(1, 'WD-2026010001', 4, 50000.00, 'e-wallet', 'GoPay', '081234567893', NULL, '2026-01-03 03:00:00', '2026-01-03 07:30:00', 1, 'completed', 'Penarikan berhasil diproses', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(2, 'WD-2026010002', 5, 100000.00, 'cash', NULL, NULL, NULL, '2026-01-03 04:30:00', '2026-01-03 08:00:00', 1, 'completed', 'Tunai diambil langsung', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(3, 'WD-2026010003', 6, 150000.00, 'e-wallet', 'OVO', '081234567895', NULL, '2026-01-04 02:00:00', '2026-01-04 06:00:00', 1, 'completed', 'Transfer OVO berhasil', NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(4, 'WD-2026010004', 7, 75000.00, 'cash', NULL, NULL, NULL, '2026-01-04 03:30:00', NULL, NULL, 'pending', NULL, NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35'),
(5, 'WD-2026010005', 8, 200000.00, 'e-wallet', 'Dana', '081234567898', NULL, '2026-01-04 07:00:00', NULL, NULL, 'pending', NULL, NULL, '2026-01-05 16:37:27', '2026-01-05 16:37:35');

--
-- Triggers `withdrawals`
--
DELIMITER $$
CREATE TRIGGER `trg_withdrawal_code` BEFORE INSERT ON `withdrawals` FOR EACH ROW BEGIN
    IF NEW.withdrawal_code IS NULL OR NEW.withdrawal_code = '' THEN
        SET NEW.withdrawal_code = CONCAT('WD', DATE_FORMAT(NOW(), '%Y%m%d'), LPAD(FLOOR(RAND() * 9999), 4, '0'));
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Structure for view `view_customer_balance`
--
DROP TABLE IF EXISTS `view_customer_balance`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `view_customer_balance`  AS SELECT `u`.`user_id` AS `user_id`, `u`.`username` AS `username`, `u`.`full_name` AS `full_name`, `u`.`balance` AS `balance`, `u`.`points` AS `points`, `u`.`level` AS `level`, count(distinct `t`.`transaction_id`) AS `total_transactions`, coalesce(sum(`t`.`total_weight`),0) AS `total_waste_kg`, coalesce(sum(`t`.`total_amount`),0) AS `total_earned` FROM (`users` `u` left join `transactions` `t` on(`u`.`user_id` = `t`.`nasabah_id` and `t`.`status` = 'completed')) WHERE `u`.`role` = 'nasabah' GROUP BY `u`.`user_id` ;

-- --------------------------------------------------------

--
-- Structure for view `view_monthly_stats`
--
DROP TABLE IF EXISTS `view_monthly_stats`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `view_monthly_stats`  AS SELECT date_format(`transactions`.`transaction_date`,'%Y-%m') AS `month`, count(0) AS `total_transactions`, count(distinct `transactions`.`nasabah_id`) AS `active_customers`, sum(`transactions`.`total_weight`) AS `total_weight_kg`, sum(`transactions`.`total_amount`) AS `total_amount_rp` FROM `transactions` WHERE `transactions`.`status` = 'completed' GROUP BY date_format(`transactions`.`transaction_date`,'%Y-%m') ORDER BY date_format(`transactions`.`transaction_date`,'%Y-%m') DESC ;

-- --------------------------------------------------------

--
-- Structure for view `view_waste_statistics`
--
DROP TABLE IF EXISTS `view_waste_statistics`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `view_waste_statistics`  AS SELECT `wc`.`category_name` AS `category_name`, `wt`.`waste_name` AS `waste_name`, count(`td`.`detail_id`) AS `transaction_count`, sum(`td`.`weight`) AS `total_weight`, avg(`td`.`price_per_unit`) AS `avg_price`, sum(`td`.`subtotal`) AS `total_value` FROM (((`waste_types` `wt` join `waste_categories` `wc` on(`wt`.`category_id` = `wc`.`category_id`)) left join `transaction_details` `td` on(`wt`.`waste_type_id` = `td`.`waste_type_id`)) left join `transactions` `t` on(`td`.`transaction_id` = `t`.`transaction_id` and `t`.`status` = 'completed')) GROUP BY `wt`.`waste_type_id` ORDER BY sum(`td`.`weight`) DESC ;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `activity_logs`
--
ALTER TABLE `activity_logs`
  ADD PRIMARY KEY (`log_id`),
  ADD KEY `idx_user` (`user_id`),
  ADD KEY `idx_action` (`action`),
  ADD KEY `idx_created` (`created_at`);

--
-- Indexes for table `articles`
--
ALTER TABLE `articles`
  ADD PRIMARY KEY (`article_id`),
  ADD UNIQUE KEY `slug` (`slug`),
  ADD KEY `idx_slug` (`slug`),
  ADD KEY `idx_author` (`author_id`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_category` (`category`);

--
-- Indexes for table `complaints`
--
ALTER TABLE `complaints`
  ADD PRIMARY KEY (`complaint_id`),
  ADD UNIQUE KEY `ticket_number` (`ticket_number`),
  ADD KEY `assigned_to` (`assigned_to`),
  ADD KEY `idx_ticket` (`ticket_number`),
  ADD KEY `idx_user` (`user_id`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_priority` (`priority`);

--
-- Indexes for table `faqs`
--
ALTER TABLE `faqs`
  ADD PRIMARY KEY (`faq_id`),
  ADD KEY `idx_category` (`category`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_order` (`order_position`);

--
-- Indexes for table `locations`
--
ALTER TABLE `locations`
  ADD PRIMARY KEY (`location_id`),
  ADD KEY `idx_city` (`city`),
  ADD KEY `idx_status` (`status`);

--
-- Indexes for table `notifications`
--
ALTER TABLE `notifications`
  ADD PRIMARY KEY (`notification_id`),
  ADD KEY `idx_user` (`user_id`),
  ADD KEY `idx_is_read` (`is_read`),
  ADD KEY `idx_type` (`type`),
  ADD KEY `idx_created` (`created_at`),
  ADD KEY `idx_notifications_user_read` (`user_id`,`is_read`);

--
-- Indexes for table `rewards`
--
ALTER TABLE `rewards`
  ADD PRIMARY KEY (`reward_id`),
  ADD UNIQUE KEY `reward_code` (`reward_code`),
  ADD KEY `idx_code` (`reward_code`),
  ADD KEY `idx_status` (`status`);

--
-- Indexes for table `schedules`
--
ALTER TABLE `schedules`
  ADD PRIMARY KEY (`schedule_id`),
  ADD KEY `assigned_to` (`assigned_to`),
  ADD KEY `idx_type` (`schedule_type`),
  ADD KEY `idx_day` (`day_of_week`),
  ADD KEY `idx_status` (`status`);

--
-- Indexes for table `system_settings`
--
ALTER TABLE `system_settings`
  ADD PRIMARY KEY (`setting_id`),
  ADD UNIQUE KEY `setting_key` (`setting_key`),
  ADD KEY `updated_by` (`updated_by`),
  ADD KEY `idx_key` (`setting_key`);

--
-- Indexes for table `transactions`
--
ALTER TABLE `transactions`
  ADD PRIMARY KEY (`transaction_id`),
  ADD UNIQUE KEY `transaction_code` (`transaction_code`),
  ADD KEY `idx_nasabah` (`nasabah_id`),
  ADD KEY `idx_petugas` (`petugas_id`),
  ADD KEY `idx_date` (`transaction_date`),
  ADD KEY `idx_code` (`transaction_code`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_transactions_nasabah_date` (`nasabah_id`,`transaction_date`),
  ADD KEY `idx_transactions_status_date` (`status`,`transaction_date`);

--
-- Indexes for table `transaction_details`
--
ALTER TABLE `transaction_details`
  ADD PRIMARY KEY (`detail_id`),
  ADD KEY `idx_transaction` (`transaction_id`),
  ADD KEY `idx_waste_type` (`waste_type_id`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`user_id`),
  ADD UNIQUE KEY `username` (`username`),
  ADD UNIQUE KEY `email` (`email`),
  ADD KEY `idx_username` (`username`),
  ADD KEY `idx_email` (`email`),
  ADD KEY `idx_role` (`role`),
  ADD KEY `idx_status` (`status`);

--
-- Indexes for table `user_rewards`
--
ALTER TABLE `user_rewards`
  ADD PRIMARY KEY (`user_reward_id`),
  ADD KEY `idx_user` (`user_id`),
  ADD KEY `idx_reward` (`reward_id`),
  ADD KEY `idx_claimed` (`is_claimed`);

--
-- Indexes for table `waste_categories`
--
ALTER TABLE `waste_categories`
  ADD PRIMARY KEY (`category_id`),
  ADD UNIQUE KEY `category_code` (`category_code`),
  ADD KEY `idx_code` (`category_code`);

--
-- Indexes for table `waste_types`
--
ALTER TABLE `waste_types`
  ADD PRIMARY KEY (`waste_type_id`),
  ADD UNIQUE KEY `waste_code` (`waste_code`),
  ADD KEY `idx_category` (`category_id`),
  ADD KEY `idx_code` (`waste_code`),
  ADD KEY `idx_status` (`status`);

--
-- Indexes for table `withdrawals`
--
ALTER TABLE `withdrawals`
  ADD PRIMARY KEY (`withdrawal_id`),
  ADD UNIQUE KEY `withdrawal_code` (`withdrawal_code`),
  ADD KEY `approved_by` (`approved_by`),
  ADD KEY `idx_user` (`user_id`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_code` (`withdrawal_code`),
  ADD KEY `idx_request_date` (`request_date`),
  ADD KEY `idx_withdrawals_user_status` (`user_id`,`status`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `activity_logs`
--
ALTER TABLE `activity_logs`
  MODIFY `log_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `articles`
--
ALTER TABLE `articles`
  MODIFY `article_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `complaints`
--
ALTER TABLE `complaints`
  MODIFY `complaint_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `faqs`
--
ALTER TABLE `faqs`
  MODIFY `faq_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT for table `locations`
--
ALTER TABLE `locations`
  MODIFY `location_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `notifications`
--
ALTER TABLE `notifications`
  MODIFY `notification_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=20;

--
-- AUTO_INCREMENT for table `rewards`
--
ALTER TABLE `rewards`
  MODIFY `reward_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `schedules`
--
ALTER TABLE `schedules`
  MODIFY `schedule_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=12;

--
-- AUTO_INCREMENT for table `system_settings`
--
ALTER TABLE `system_settings`
  MODIFY `setting_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

--
-- AUTO_INCREMENT for table `transactions`
--
ALTER TABLE `transactions`
  MODIFY `transaction_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=25;

--
-- AUTO_INCREMENT for table `transaction_details`
--
ALTER TABLE `transaction_details`
  MODIFY `detail_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=62;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `user_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=28;

--
-- AUTO_INCREMENT for table `user_rewards`
--
ALTER TABLE `user_rewards`
  MODIFY `user_reward_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `waste_categories`
--
ALTER TABLE `waste_categories`
  MODIFY `category_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `waste_types`
--
ALTER TABLE `waste_types`
  MODIFY `waste_type_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=23;

--
-- AUTO_INCREMENT for table `withdrawals`
--
ALTER TABLE `withdrawals`
  MODIFY `withdrawal_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `activity_logs`
--
ALTER TABLE `activity_logs`
  ADD CONSTRAINT `activity_logs_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE SET NULL;

--
-- Constraints for table `articles`
--
ALTER TABLE `articles`
  ADD CONSTRAINT `articles_ibfk_1` FOREIGN KEY (`author_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE;

--
-- Constraints for table `complaints`
--
ALTER TABLE `complaints`
  ADD CONSTRAINT `complaints_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `complaints_ibfk_2` FOREIGN KEY (`assigned_to`) REFERENCES `users` (`user_id`) ON DELETE SET NULL;

--
-- Constraints for table `notifications`
--
ALTER TABLE `notifications`
  ADD CONSTRAINT `notifications_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE;

--
-- Constraints for table `schedules`
--
ALTER TABLE `schedules`
  ADD CONSTRAINT `schedules_ibfk_1` FOREIGN KEY (`assigned_to`) REFERENCES `users` (`user_id`) ON DELETE SET NULL;

--
-- Constraints for table `system_settings`
--
ALTER TABLE `system_settings`
  ADD CONSTRAINT `system_settings_ibfk_1` FOREIGN KEY (`updated_by`) REFERENCES `users` (`user_id`) ON DELETE SET NULL;

--
-- Constraints for table `transactions`
--
ALTER TABLE `transactions`
  ADD CONSTRAINT `transactions_ibfk_1` FOREIGN KEY (`nasabah_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE,
  ADD CONSTRAINT `transactions_ibfk_2` FOREIGN KEY (`petugas_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE;

--
-- Constraints for table `transaction_details`
--
ALTER TABLE `transaction_details`
  ADD CONSTRAINT `transaction_details_ibfk_1` FOREIGN KEY (`transaction_id`) REFERENCES `transactions` (`transaction_id`) ON DELETE CASCADE,
  ADD CONSTRAINT `transaction_details_ibfk_2` FOREIGN KEY (`waste_type_id`) REFERENCES `waste_types` (`waste_type_id`) ON DELETE CASCADE;

--
-- Constraints for table `user_rewards`
--
ALTER TABLE `user_rewards`
  ADD CONSTRAINT `user_rewards_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE,
  ADD CONSTRAINT `user_rewards_ibfk_2` FOREIGN KEY (`reward_id`) REFERENCES `rewards` (`reward_id`) ON DELETE CASCADE;

--
-- Constraints for table `waste_types`
--
ALTER TABLE `waste_types`
  ADD CONSTRAINT `waste_types_ibfk_1` FOREIGN KEY (`category_id`) REFERENCES `waste_categories` (`category_id`) ON DELETE CASCADE;

--
-- Constraints for table `withdrawals`
--
ALTER TABLE `withdrawals`
  ADD CONSTRAINT `withdrawals_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE,
  ADD CONSTRAINT `withdrawals_ibfk_2` FOREIGN KEY (`approved_by`) REFERENCES `users` (`user_id`) ON DELETE SET NULL;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;

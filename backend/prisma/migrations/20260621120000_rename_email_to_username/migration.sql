-- Đổi auth từ email sang username + thêm name (giữ nguyên dữ liệu user cũ).
-- Giá trị email cũ trở thành username để user cũ vẫn đăng nhập được bằng password sẵn có.
ALTER TABLE "users" RENAME COLUMN "email" TO "username";
ALTER INDEX "users_email_key" RENAME TO "users_username_key";
ALTER TABLE "users" ADD COLUMN "name" TEXT NOT NULL DEFAULT '';

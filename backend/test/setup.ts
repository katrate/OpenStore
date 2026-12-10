/** Runs before every test file: satisfy config.ts env requirements without a real DB. */
process.env.DATABASE_URL ??= "postgresql://user:pass@localhost:5432/openstore?sslmode=disable";
process.env.STORE_REPO ??= "example/OpenStore";
process.env.STORE_BRANCH ??= "main";
process.env.NODE_ENV = "test";

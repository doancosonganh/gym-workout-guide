import bcrypt


def hash_password(password: str) -> str:
    password_bytes = password.encode("utf-8")
    salt = bcrypt.gensalt()
    hashed = bcrypt.hashpw(password_bytes, salt)
    return hashed.decode("utf-8")


if __name__ == "__main__":
    sample_password = "123"
    hashed_password = hash_password(sample_password)

    print("Original password:", sample_password)
    print("Hashed password:", hashed_password)
    print("Hash successful:", hashed_password.startswith("$2b$"))
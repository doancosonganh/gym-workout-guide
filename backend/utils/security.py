import os
import bcrypt   
from cryptography.fernet import Fernet

_DEFAULT_KEY = Fernet.generate_key()


def _get_fernet() -> Fernet:
    env_key = os.getenv("FERNET_KEY")
    key = env_key.encode("utf-8") if env_key else _DEFAULT_KEY
    return Fernet(key)


def hash_password(password: str) -> str:
    password_bytes = password.encode("utf-8")
    salt = bcrypt.gensalt()
    hashed = bcrypt.hashpw(password_bytes, salt)
    return hashed.decode("utf-8")


def verify_password(password: str, hashed_password: str) -> bool:
    return bcrypt.checkpw(
        password.encode("utf-8"),
        hashed_password.encode("utf-8"),
    )


def encrypt_note(plain_note: str) -> str:
    token = _get_fernet().encrypt(plain_note.encode("utf-8"))
    return token.decode("utf-8")


def decrypt_note(encrypted_note: str) -> str:
    plain = _get_fernet().decrypt(encrypted_note.encode("utf-8"))
    return plain.decode("utf-8")


if __name__ == "__main__":
    sample_password = "123"
    hash_1 = hash_password(sample_password)
    hash_2 = hash_password(sample_password)

    print("Original password:", sample_password)
    print("Hash 1:", hash_1)
    print("Hash 2:", hash_2)
    print("2 hash khac nhau:", hash_1 != hash_2)
    print("Verify dung:", verify_password(sample_password, hash_1))
    print("Verify sai:", verify_password("456", hash_1))

    note = "Dau vai phai, han che day ta nang"
    encrypted = encrypt_note(note)
    decrypted = decrypt_note(encrypted)
    print("Encrypted note:", encrypted)
    print("Decrypted note:", decrypted)
#!/usr/bin/env python3
import sys, json
from datetime import datetime, timedelta, timezone
from pathlib import Path
from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.x509.oid import NameOID, ExtendedKeyUsageOID

PUB = Path('/tmp/spoofoogle/app/public_tls')

def pub_bytes(k):
    return k.public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)

def verify_child(child, parent):
    key = parent.public_key()
    key.verify(child.signature, child.tbs_certificate_bytes, ec.ECDSA(child.signature_hash_algorithm))

def issuer_key(issuer):
    expected = issuer.public_key()
    for candidate in range(1, 1024):
        key = ec.derive_private_key(candidate, ec.SECP384R1())
        if pub_bytes(key.public_key()) == pub_bytes(expected):
            return key
    raise SystemExit('issuer key not found')

def main():
    hosts = sys.argv[1].split(',')
    out = Path(sys.argv[2])
    issuer = x509.load_pem_x509_certificate((PUB/'issuer.pem').read_bytes())
    parent = x509.load_pem_x509_certificate((PUB/'parent.pem').read_bytes())
    anchor = x509.load_pem_x509_certificate((PUB/'anchor.pem').read_bytes())
    verify_child(issuer, parent); verify_child(parent, anchor); verify_child(anchor, anchor)
    ikey = issuer_key(issuer)
    lkey = ec.generate_private_key(ec.SECP384R1())
    now = datetime.utcnow()
    nb = max(issuer.not_valid_before, now - timedelta(days=1))
    na = min(issuer.not_valid_after, now + timedelta(days=365))
    child = (x509.CertificateBuilder()
        .subject_name(x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, hosts[0])]))
        .issuer_name(issuer.subject).public_key(lkey.public_key())
        .serial_number(x509.random_serial_number())
        .not_valid_before(nb).not_valid_after(na)
        .add_extension(x509.SubjectAlternativeName([x509.DNSName(h) for h in hosts]), critical=False)
        .add_extension(x509.BasicConstraints(ca=False, path_length=None), critical=True)
        .add_extension(x509.ExtendedKeyUsage([ExtendedKeyUsageOID.SERVER_AUTH]), critical=False)
        .add_extension(x509.KeyUsage(digital_signature=True, content_commitment=False, key_encipherment=False,
            data_encipherment=False, key_agreement=False, key_cert_sign=False, crl_sign=False,
            encipher_only=False, decipher_only=False), critical=True)
        .sign(ikey, hashes.SHA256()))
    verify_child(child, issuer)
    chain = child.public_bytes(serialization.Encoding.PEM) + issuer.public_bytes(serialization.Encoding.PEM) + parent.public_bytes(serialization.Encoding.PEM) + anchor.public_bytes(serialization.Encoding.PEM)
    out.with_suffix('.chain.pem').write_bytes(chain)
    out.with_suffix('.key.pem').write_bytes(lkey.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()))
    print(json.dumps({'hosts': hosts, 'chain': str(out.with_suffix('.chain.pem')), 'key': str(out.with_suffix('.key.pem')), 'not_before': nb.isoformat(), 'not_after': na.isoformat()}))

if __name__ == '__main__':
    main()

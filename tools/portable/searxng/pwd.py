"""Rustine Windows pour SearXNG.

searx/valkeydb.py importe le module Unix « pwd », absent sous Windows. Il ne s'en
sert qu'en cas d'échec de connexion à Valkey, qui n'est pas configuré ici. Ce module
minimal permet l'import ; il est placé en tête du PYTHONPATH par bin\\searxng.cmd.
"""
import collections
import getpass

struct_passwd = collections.namedtuple(
    "struct_passwd", "pw_name pw_passwd pw_uid pw_gid pw_gecos pw_dir pw_shell"
)


def getpwuid(uid):
    return struct_passwd(getpass.getuser(), "x", uid, 0, "", "", "")

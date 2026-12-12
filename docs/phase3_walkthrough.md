# Phase III Walkthrough: the PDB

**Built:** `database/setup/01` to `05`. **Run:** see the README. Scripts 01 to 04 run as SYSDBA inside the container, so no SYS
password is stored. With SQLcl you can also use `sqlcl sys@localhost:1521/FREE as sysdba`.

## Likely defence questions
**What is a PDB?** A complete database for an application inside a container database (CDB). The CDB shares memory, redo logs and control files.

**Why not enable ARCHIVELOG for one PDB?** Redo logs and the control file belong to the CDB and mix the changes of all PDBs.

**Did you enable ARCHIVELOG?** This local CDB was already in ARCHIVELOG mode when the script first ran, so no restart was needed. The steps are in the script.

**What does SAVE STATE do?** The PDB opens by itself after a restart.

**What does FILE_NAME_CONVERT do?** It says where to put the copies of the PDB$SEED files.

**Difference between default tablespace and quota?** The default says where objects go. The quota says how much space the user may use there.

**Why separate data and index tablespaces?** To manage size, place and backup separately. It does not make queries faster by itself.

**Where is EM Express?** It was removed in 23ai. We use SQL Developer instead, as the brief allows. Its VS Code version has no tablespaces page, so `queries/07_tablespaces_page.sql` shows the same information. On 19c the port would be 5553.

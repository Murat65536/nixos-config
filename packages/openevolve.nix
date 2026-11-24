{
  lib,
  buildPythonPackage,
  fetchPypi,
  setuptools,
  openai,
  pyyaml,
  numpy,
  tqdm,
  flask,
  dacite,
}:

buildPythonPackage rec {
  pname = "openevolve";
  version = "0.4.0";
  pyproject = true;

  src = fetchPypi {
    inherit pname version;
    hash = "sha256-WffxJXN4Wsp3gIc11Ee1iOM5BqoUgBCbexMkxlK5Gtg=";
  };

  build-system = [ setuptools ];

  # nixpkgs' dacite is 1.9.2, but its GitHub tag still declares 1.9.1 in the
  # package metadata, so the >=1.9.2 runtime check fails spuriously.
  pythonRelaxDeps = [ "dacite" ];

  dependencies = [
    openai
    pyyaml
    numpy
    tqdm
    flask
    dacite
  ];

  pythonImportsCheck = [ "openevolve" ];

  meta = {
    description = "Evolutionary coding agent; open-source implementation of AlphaEvolve";
    homepage = "https://github.com/algorithmicsuperintelligence/openevolve";
    license = lib.licenses.asl20;
    mainProgram = "openevolve-run";
  };
}

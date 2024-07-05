#!/usr/bin/env python3

from jinja2 import Environment, FileSystemLoader
import os
from pathlib import Path
import re
import argparse


class Hdf:
    '''
    Extract metadata from HDF file name
    example: damc_fmc2zup_example_design_mpsoc_0.0.0-30-g1bbef14e-devbranch.xsa

    projname ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^      
    version  ----------------------------------^^^^^
    commits  ----------------------------------------^^
    hash     --------------------------------------------^^^^^^^^
    branch   -----------------------------------------------------^^^^^^^^^

    also available:
    abspath, filename, basename

    These values can then be used in jinja2 template files

    '''
    RE_HDFNAME = re.compile(
        r'(?P<projname>.+)[-_][vV]?(?P<version>\d+\.\d+\.\d+)(?P<opt1>-(?P<commits>\d+)-g(?P<hash>[0-9a-f]+))?(?P<opt2>-(?P<branch>.+))?$'
    )

    def __init__(self, path: Path):
        self.abspath, self.filename, self.basename = str(path), path.name, path.stem

        match = self.RE_HDFNAME.match(self.basename)
        meta = match.groupdict() if match else None

        for attr in ['projname', 'version', 'commits', 'hash', 'branch']:
            self.__setattr__(attr, meta[attr] if meta and meta[attr] else '')


class RecipeGen:
    '''
    Create Yocto recipes for HDF files by rendering Jinja2 template files
    '''

    def __init__(self, args):
        '''
        projdir = root dir of FWK project
        layerdir = path to Yocto HDF layer
        '''
        self.projdir, self.layerdir, self.debug = (
            args.projdir,
            args.layerdir,
            args.debug,
        )

    def get_hdf(self, fileglob: str):
        '''
        Resolve glob expression, return Hdf object
        '''
        files = Path(self.projdir).glob(fileglob)
        # If multiple files are found, use the most recent one
        hdf_path = sorted(files, key=lambda p: p.stat().st_mtime)[-1]
        self.hdf = Hdf(hdf_path)
        return self.hdf

    def process_template(self, srcfile: str, destfile: str):
        '''
        Process template file; create recipe from it
        '''
        if self.debug:
            print(f'Processing template {srcfile}')

        env = Environment(loader=FileSystemLoader('/'))
        env.globals['get_hdf'] = self.get_hdf
        template = env.get_template(srcfile)

        rendered_lines = template.render().split('\n')
        # Remove leading empty lines
        while rendered_lines[0].strip() == '':
            rendered_lines.pop(0)

        # If we're creating a .bb (not .bbappend) then name it according to the HDF project
        if destfile.endswith('.bb'):
            newname = self.hdf.projname.replace('_', '-')
            if self.hdf.version:
                newname += f'_{self.hdf.version}'
            destfile = os.path.join(os.path.dirname(destfile), f'{newname}.bb')

        with open(destfile, 'w') as f:
            f.write('\n'.join(rendered_lines))

    def process_layer(self):
        '''
        Find jinja2 templates in the layer and process them one by one
        '''
        for p in Path(self.layerdir).rglob('*.jinja2'):
            srcfile = str(p)
            destfile = re.sub(r'\.jinja2$', '', srcfile)
            self.process_template(srcfile, destfile)


def main():
    parser = argparse.ArgumentParser(
        description='Create static recipe(s) from FWK artifacts (HDF and mapfiles)'
    )

    parser.add_argument('-p', '--projdir', type=str, help='project root directory')
    parser.add_argument('-l', '--layerdir', type=str, help='yocto layer directory')
    parser.add_argument('-d', '--debug', action='store_true', help='debug mode')

    args = parser.parse_args()
    RecipeGen(args).process_layer()


if __name__ == '__main__':
    main()

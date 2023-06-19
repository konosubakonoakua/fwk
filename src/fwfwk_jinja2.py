# ------------------------------------------------------------------------------
# --          ____  _____________  __                                         --
# --         / __ \/ ____/ ___/\ \/ /                 _   _   _               --
# --        / / / / __/  \__ \  \  /                 / \ / \ / \              --
# --       / /_/ / /___ ___/ /  / /               = ( M | S | K )=            --
# --      /_____/_____//____/  /_/                   \_/ \_/ \_/              --
# --                                                                          --
# ------------------------------------------------------------------------------
# --! @copyright (c) 2023 DESY
# --! SPDX-License-Identifier: Apache-2.0
# ------------------------------------------------------------------------------
# --! @date 2023-05-31
# --! @author Burak Dursun <burak.dursun@desy.de>
# ------------------------------------------------------------------------------
# --! @brief renders jinja2 template using command line json arguments
# ------------------------------------------------------------------------------

import sys
import json
import jinja2

context = json.loads(sys.argv[1])

templateLoader = jinja2.FileSystemLoader(searchpath="/")
templateEnv = jinja2.Environment(loader=templateLoader)
template = templateEnv.get_template(sys.argv[2])
generate = template.render(context)

with open(sys.argv[3], "w", encoding="utf-8") as fh:
  fh.write(generate)

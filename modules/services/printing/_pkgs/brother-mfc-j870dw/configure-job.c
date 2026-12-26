// SPDX-License-Identifier: GPL-2.0-or-later
// Use Brother's model-specific translation tables, but let libcups parse the
// PPD and job instead of brcupsconfig.c's substring matching and system().
#include <cups/cups.h>
#include <cups/ppd.h>
#include <err.h>
#include <string.h>
#include <strings.h>
#include <unistd.h>
#include "brcups_commands.h"

static char *marked(ppd_file_t *ppd, const char *key) {
    ppd_choice_t *c = ppdFindMarkedChoice(ppd, key);
    if (!c && !strcmp(key, "PageSize"))
        c = ppdFindMarkedChoice(ppd, "PageRegion");
    if (!c)
        errx(1, "Missing MFC-J870DW PPD setting: %s", key);
    return c->choice;
}

// IPP quality levels are draft (3), normal (4) and high (5). PlainFast
// exists in the binary but isn't a choice in the J870DW PPD.
static const char *quality_mode(const char *media, const char *quality) {
    int high = !strcmp(quality, "5");
    if (!strcmp(media, "Plain") || !strcmp(media, "PlainDuplex") ||
        !strcmp(media, "HagakiAtena"))
        return high ? "Best" : "PlainNormal";
    if (!strcmp(media, "Glossy") || !strcmp(media, "BrotherGlossyR")) {
        if (!strcmp(quality, "3")) return "Fast";
        return high ? "Best" : "Photo";
    }
    if (!strcmp(media, "PrintableDisc")) return "DiscNormal";
    if (!strcmp(media, "HagakiUra")) return high ? "Best" : "Photo";
    if (!strcmp(media, "Transparencies")) return "Normal";
    return high ? "Photo" : "Normal";
}

static void normalize(ppd_file_t *ppd, int n, cups_option_t *opts) {
    const char *duplex = cupsGetOption("BRDuplex", n, opts);
    const char *color = cupsGetOption("print-color-mode", n, opts);
    const char *quality = cupsGetOption("print-quality", n, opts);

    // cupsMarkOptions translates sides= to Duplex. Also accept the original
    // Brother spelling for clients with saved settings from older queues.
    if (duplex && !cupsGetOption("Duplex", n, opts))
        ppdMarkOption(ppd, "Duplex", duplex);
    if (strcmp(marked(ppd, "Duplex"), "None") &&
        !strcmp(marked(ppd, "BRMediaType"), "Plain"))
        ppdMarkOption(ppd, "BRMediaType", "PlainDuplex");

    if (!color) color = cupsGetOption("ColorModel", n, opts);
    if (color && !cupsGetOption("BRMonoColor", n, opts)) {
        if (!strcasecmp(color, "monochrome") || !strcasecmp(color, "Gray") ||
            !strcasecmp(color, "Black"))
            ppdMarkOption(ppd, "BRMonoColor", "Mono");
        else if (!strcasecmp(color, "color") || !strcasecmp(color, "RGB"))
            ppdMarkOption(ppd, "BRMonoColor", "Color");
    }

    if (quality && !cupsGetOption("BRResolution", n, opts))
        ppdMarkOption(ppd, "BRResolution", quality_mode(marked(ppd, "BRMediaType"), quality));
    if (ppdConflicts(ppd))
        errx(1, "Conflicting MFC-J870DW paper, quality or duplex settings");
}

// Brother stores commands as "-flag value" or "-flag " for numeric options.
// Keep the flag and its value separate so no shell interprets job settings.
static void add_command(char **args, int *count, const char *command, char *value) {
    char *flag = strdup(command);
    if (!flag) err(1, "strdup");
    char *space = strchr(flag, ' ');
    if (!space || (!value && !space[1]))
        errx(1, "Malformed Brother command: %s", command);
    *space = '\0';
    args[(*count)++] = flag;
    args[(*count)++] = value ? value : space + 1;
}

int main(int argc, char **argv) {
    if (argc != 4) errx(1, "Expected PPD, CUPS options and brprintconf path");
    ppd_file_t *ppd = ppdOpenFile(argv[1]);
    if (!ppd) errx(1, "Cannot open MFC-J870DW PPD: %s", argv[1]);
    cups_option_t *opts = NULL;
    int n = cupsParseOptions(argv[2], 0, &opts);
    ppdMarkDefaults(ppd);
    cupsMarkOptions(ppd, n, opts);
    normalize(ppd, n, opts);

    // One argv pair per table entry, plus program, -rcfile, path and NULL.
    char *args[2 * (sizeof(ppdcommand_all_list) / sizeof(*ppdcommand_all_list) +
                    sizeof(PPDdefaultN) / sizeof(*PPDdefaultN)) + 4];
    int count = 0;
    args[count++] = "brprintconf_mfcj870dw";
    for (int i = 0; ppdcommand_all_list[i]; i++) {
        PPDCOMMAND *table = ppdcommand_all_list[i];
        const char *key = table->label + strlen("Default");
        if (!strcmp(key, "BRDuplex")) key = "Duplex";
        const char *value = marked(ppd, key);
        PPDCOMMANDLIST *item = table->ppdcommandlist;
        while (item->value && strcmp(item->value, value)) item++;
        if (!item->value) errx(1, "Unsupported %s: %s", key, value);
        add_command(args, &count, item->brcommand, NULL);
    }
    for (CMDLINELIST *item = PPDdefaultN; item->option; item++) {
        char *value = marked(ppd, item->option + strlen("Default"));
        add_command(args, &count, item->value, value);
    }
    args[count++] = "-rcfile";
    args[count++] = "job.rc";
    args[count] = NULL;
    execv(argv[3], args);
    err(1, "Cannot execute brprintconf_mfcj870dw");
}

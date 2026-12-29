import 'package:flutter/material.dart';
import 'package:indian_constitution/reading/clauses.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

final _onlyStars = RegExp(r'^[\s*.;]+$');

/// The enacted text, laid out the way a statute is: numbers hanging in the
/// margin, sub-clauses stepped in, provisos set apart.
class ClauseView extends StatelessWidget {
  final List<Clause> clauses;

  ClauseView(String text, {super.key}) : clauses = layOut(text);

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final clause in clauses) _line(context, clause)],
      ),
    );
  }

  Widget _line(BuildContext context, Clause clause) {
    final body = Theme.of(context).reading.articleBody;
    final marker = clause.marker;
    // The official text prints asterisks where words were taken out.
    final omitted = _onlyStars.hasMatch(clause.text) && clause.text.isNotEmpty;
    final style = clause.aside || omitted
        ? body.copyWith(color: AppColors.inkSoft)
        : body;
    final text = Text(
      omitted ? 'Omitted by a later amendment.' : clause.text,
      style: omitted ? style.copyWith(fontStyle: FontStyle.italic) : style,
    );
    final scale = MediaQuery.textScalerOf(context).scale(1);

    return Padding(
      padding: EdgeInsets.only(
        left: clause.depth * 22.0 + (clause.aside ? 22 : 0),
        bottom: clause.depth == 0 ? 16 : 11,
      ),
      child: marker == null
          ? text
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 38 * scale,
                  child: Text(
                    marker,
                    style: body.copyWith(
                      fontWeight: clause.depth == 0
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: AppColors.chakra,
                    ),
                  ),
                ),
                Expanded(child: text),
              ],
            ),
    );
  }
}

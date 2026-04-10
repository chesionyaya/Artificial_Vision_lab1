# Task 4 Checklist (PDF 1.4)

## A. Prepare image pairs (horizontal, width > height)
1. In MATLAB run:
```matlab
cd('/Users/chesionyaya/Documents/MATLAB/Lab1AV/Codes/task4');
task4_prepare_inputs
```
2. Upload images from `task4/input_pairs/` to Colab demos.

## B. Run LoFTR demo (Mandatory)
Use the official LoFTR Colab link from the PDF annotation:
- https://colab.research.google.com/drive/1BgNIOjFHauFoNB95LGesHBIjioX74USW?usp=sharing#scrollTo=1vcYjx3HFUcw

For each pair:
1. Set image type (indoor/outdoor) as requested in demo.
2. Run matching.
3. Record number of matches and qualitative distribution.

## C. Run LightGlue demo (Mandatory)
Use the official demo notebook:
- https://github.com/cvg/LightGlue/blob/main/demo.ipynb
- https://colab.research.google.com/drive/1UMhJD9MnnmkU-4l3X9xtoUxlrMOtSKsL#scrollTo=PRut2JYRbpaY

For each pair:
1. Run matching.
2. Record number of matches and runtime.

## D. Fill the result template
Fill:
- `/Users/chesionyaya/Documents/MATLAB/Lab1AV/Codes/task4/task4_results_template.csv`

Required comments in report:
1. Global well-textured scene: quality and spatial distribution.
2. Textureless scene: where methods fail/survive.
3. Motion blur scene: robustness and degradation.
4. LoFTR vs LightGlue: performance and speed comparison.

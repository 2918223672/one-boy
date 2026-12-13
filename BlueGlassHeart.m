clear; clc; close all;

fig = figure('Color', [0.008 0.015 0.03], 'Position', [100, 100, 900, 950], 'MenuBar', 'none', 'ToolBar', 'none');
ax = axes('Parent', fig, 'Color', [0.008 0.015 0.03]);
hold(ax, 'on'); axis(ax, 'equal'); axis(ax, 'off');
view(ax, [0, 8]);

%% 1. 高分辨率隐式曲面与网格平滑
N = 150;
lin = linspace(-1.35, 1.35, N);
[X, Y, Z] = meshgrid(lin, lin, lin);
F_val = (X.^2 + (9/4)*Y.^2 + Z.^2 - 1).^3 - (X.^2).*(Z.^3) - (9/80)*(Y.^2).*(Z.^3);
F_val = smooth3(F_val, 'gaussian', 3, 0.8); % 消除体素阶梯锯齿

[faces, verts] = isosurface(X, Y, Z, F_val, 0);
v_normals = isonormals(X, Y, Z, F_val, verts);
v_normals = v_normals ./ (vecnorm(v_normals, 2, 2) + eps);

v1 = verts(faces(:,1), :);
v2 = verts(faces(:,2), :);
v3 = verts(faces(:,3), :);
centers = (v1 + v2 + v3) / 3;

%% 2. 玻璃碎片划分与双层厚度构建
rng(42);
num_shards = 68;
idx_seeds = randperm(size(centers, 1), num_shards);
seeds = centers(idx_seeds, :);

dist_mat = sqrt(max(0, sum(centers.^2, 2) + sum(seeds.^2, 2).' - 2 * (centers * seeds.')));
[~, shard_id] = min(dist_mat, [], 2);
sorted_dist = sort(dist_mat, 2);
is_crack = (sorted_dist(:,2) - sorted_dist(:,1)) < 0.024;

% 计算基于视角的菲涅尔透明度：正面极度通透，边缘强烈反光
view_dir = [0, -1, 0.14];
view_dir = view_dir / norm(view_dir);
cos_theta = abs(v_normals * view_dir.');
fresnel_alpha = 0.04 + 0.55 * (1 - cos_theta).^3.2;

for k = 1:num_shards
    sc = seeds(k, :);
    if sc(1) < -0.18 && sc(3) > 0.05 && rand() < 0.85, continue; end
    if sc(1) < -0.35 && sc(3) > -0.25 && rand() < 0.55, continue; end
    
    mask = (shard_id == k);
    if ~any(mask), continue; end
    
    explode_dir = sc / (norm(sc) + eps);
    if sc(1) < 0
        offset = explode_dir * (0.012 + 0.025 * rand());
    else
        offset = explode_dir * (0.004 + 0.008 * rand());
    end
    
    sub_faces = faces(mask, :);
    outer_verts = verts + offset;
    inner_verts = verts * 0.965 + offset; % 内壁收缩构建玻璃厚度
    
    % 内层玻璃折射壁
    patch('Vertices', inner_verts, 'Faces', sub_faces, 'VertexNormals', -v_normals, ...
        'FaceColor', [0.55, 0.85, 1.0], 'FaceAlpha', 0.10, 'EdgeColor', 'none', ...
        'FaceLighting', 'phong', 'AmbientStrength', 0.2, 'DiffuseStrength', 0.3, ...
        'SpecularStrength', 0.9, 'SpecularExponent', 80);
    
    % 外层高光泽菲涅尔玻璃壁
    patch('Vertices', outer_verts, 'Faces', sub_faces, 'VertexNormals', v_normals, ...
        'FaceColor', [0.82, 0.95, 1.0], 'FaceAlpha', 'interp', ...
        'FaceVertexAlphaData', fresnel_alpha, 'AlphaDataMapping', 'none', ...
        'EdgeColor', 'none', 'FaceLighting', 'phong', ...
        'AmbientStrength', 0.15, 'DiffuseStrength', 0.25, ...
        'SpecularStrength', 1.0, 'SpecularExponent', 120, 'SpecularColorReflectance', 1.0);
    
    % 锐利玻璃断口高光边
    crack_faces = faces(mask & is_crack, :);
    if ~isempty(crack_faces)
        patch('Vertices', outer_verts, 'Faces', crack_faces, 'VertexNormals', v_normals, ...
            'FaceColor', [0.88, 0.98, 1.0], 'FaceAlpha', 0.48, ...
            'EdgeColor', [0.95, 0.99, 1.0], 'EdgeAlpha', 0.55, 'LineWidth', 0.6, ...
            'FaceLighting', 'phong', 'SpecularStrength', 1.0, 'SpecularExponent', 140);
    end
end

%% 3. 内部浓稠淡蓝色荧光液体
liq_verts = verts * 0.945;
liq_centers = centers * 0.945;
wave = 0.035 * sin(7 * liq_centers(:,1)) .* cos(7 * liq_centers(:,2));
surface_z = 0.18 * liq_centers(:,1) - 0.12 + wave;

liq_mask = liq_centers(:,3) < surface_z;
patch('Vertices', liq_verts, 'Faces', faces(liq_mask, :), 'VertexNormals', v_normals, ...
    'FaceColor', [0.12, 0.68, 1.0], 'FaceAlpha', 0.72, 'EdgeColor', 'none', ...
    'FaceLighting', 'phong', 'AmbientStrength', 0.85, 'DiffuseStrength', 0.8, ...
    'SpecularStrength', 1.0, 'SpecularExponent', 50);

[lx, ly] = meshgrid(linspace(-1.1, 1.1, 90), linspace(-0.7, 0.7, 90));
lz = 0.18 * lx - 0.12 + 0.035 * sin(7*lx).*cos(7*ly);
in_heart = ((lx.^2 + (9/4)*ly.^2 + lz.^2 - 1).^3 - (lx.^2).*(lz.^3) - (9/80)*(ly.^2).*(lz.^3)) < -0.025;
lz(~in_heart) = NaN;
surf(ax, lx, ly, lz, 'FaceColor', [0.38, 0.86, 1.0], 'FaceAlpha', 0.82, ...
    'EdgeColor', 'none', 'FaceLighting', 'phong', 'AmbientStrength', 0.8, ...
    'SpecularStrength', 1.0, 'SpecularExponent', 80);

%% 4. 左侧缺口渗漏液流与水滴
t = linspace(0, 1, 100)';
draw_liquid_stream(ax, -0.65 - 0.12*sin(2.5*t) - 0.08*t, 0.08*cos(4*t), -0.22 - 1.35*t, 0.052*(1 - 0.65*t) + 0.011*sin(18*t));

t2 = linspace(0, 1, 60)';
draw_liquid_stream(ax, -0.45 - 0.03*t2, 0.15*ones(size(t2)), -0.55 - 0.65*t2, 0.016*(1 - 0.7*t2));
draw_liquid_stream(ax, -0.22 + 0.02*sin(6*t2), -0.1*ones(size(t2)), -0.82 - 0.55*t2, 0.014*(1 - 0.8*t2));

[sx, sy, sz] = sphere(24);
drops = [
    -0.82,  0.05, -1.65, 0.028;
    -0.78, -0.04, -1.80, 0.020;
    -0.48,  0.15, -1.28, 0.018;
    -0.21, -0.10, -1.45, 0.015;
    -0.92,  0.02, -0.85, 0.016;
    -0.88, -0.06, -1.10, 0.012;
];
for i = 1:size(drops, 1)
    r = drops(i, 4);
    surf(ax, sx*r + drops(i,1), sy*r + drops(i,2), sz*r*1.4 + drops(i,3), ...
        'FaceColor', [0.45, 0.88, 1.0], 'FaceAlpha', 0.88, 'EdgeColor', 'none', ...
        'FaceLighting', 'phong', 'AmbientStrength', 0.9, 'SpecularStrength', 1.0, 'SpecularExponent', 90);
end

num_stars = 220;
star_pts = (rand(num_stars, 3) * 2 - 1) .* [0.9, 0.5, 0.9];
val_stars = (star_pts(:,1).^2 + (9/4)*star_pts(:,2).^2 + star_pts(:,3).^2 - 1).^3 ...
          - (star_pts(:,1).^2).*(star_pts(:,3).^3) - (9/80)*(star_pts(:,2).^2).*(star_pts(:,3).^3);
z_lim = 0.18 * star_pts(:,1) - 0.14;
valid_stars = star_pts(val_stars < -0.08 & star_pts(:,3) < z_lim, :);
scatter3(ax, valid_stars(:,1), valid_stars(:,2), valid_stars(:,3), ...
    16, [0.8, 0.96, 1.0], 'filled', 'MarkerFaceAlpha', 0.9);

%% 5. 多角度冷冽光学照明
light(ax, 'Position', [0.15, -0.15, -0.25], 'Color', [0.15, 0.75, 1.0], 'Style', 'local');
light(ax, 'Position', [-1.8, -1.5, 1.8], 'Color', [0.85, 0.96, 1.0], 'Style', 'infinite');
light(ax, 'Position', [1.8, -1.2, 1.2], 'Color', [0.65, 0.88, 1.0], 'Style', 'infinite');
light(ax, 'Position', [0.0, 2.0, 0.5], 'Color', [0.3, 0.65, 1.0], 'Style', 'infinite');
lighting(ax, 'phong');

xlim(ax, [-1.4, 1.4]);
ylim(ax, [-1.0, 1.0]);
zlim(ax, [-1.9, 1.3]);
disableDefaultInteractivity(ax);

function draw_liquid_stream(ax, x, y, z, r)
    theta = linspace(0, 2*pi, 28);
    X_tube = x + r .* cos(theta);
    Y_tube = y + r .* sin(theta);
    Z_tube = repmat(z, 1, 28);
    surf(ax, X_tube, Y_tube, Z_tube, ...
        'FaceColor', [0.28, 0.82, 1.0], 'FaceAlpha', 0.84, 'EdgeColor', 'none', ...
        'FaceLighting', 'phong', 'AmbientStrength', 0.85, 'SpecularStrength', 1.0, 'SpecularExponent', 80);
end
